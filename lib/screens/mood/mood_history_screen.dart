import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../theme/calm_theme.dart';
import '../../utils/spanish_dates.dart';
import '../../widgets/calm_segmented.dart';
import '../patient/patient_card.dart';
import '../patient/patient_progress.dart';
import 'mood_faces.dart';
import 'mood_week_chart.dart';
import '../../widgets/calm_ui.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Paleta compartida de estados de ánimo
// ─────────────────────────────────────────────────────────────────────────────
class MoodData {
  static const moods = [
    MoodInfo(0, Icons.sentiment_very_dissatisfied_rounded,
        Color(0xFFEF4444), Color(0xFFFF8A80), 'Muy mal'),
    MoodInfo(1, Icons.sentiment_dissatisfied_rounded,
        Color(0xFFF97316), Color(0xFFFFAB40), 'Mal'),
    MoodInfo(2, Icons.sentiment_neutral_rounded,
        Color(0xFFF59E0B), Color(0xFFFFD740), 'Regular'),
    MoodInfo(3, Icons.sentiment_satisfied_rounded,
        Color(0xFF84CC16), Color(0xFFCCFF90), 'Bien'),
    MoodInfo(4, Icons.sentiment_very_satisfied_rounded,
        Color(0xFF22C55E), Color(0xFF69F0AE), 'Excelente'),
  ];

  static String todayKey() {
    final n = DateTime.now();
    return '${n.year}-${n.month.toString().padLeft(2, '0')}-${n.day.toString().padLeft(2, '0')}';
  }

  static String keyFor(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  /// Guarda un nuevo registro de ánimo (permite múltiples por día)
  static Future<void> save(int value) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    final now = DateTime.now();
    await FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('moods')
        .add({
      'value': value,
      'label': moods[value].label,
      'date': keyFor(now),
      'hour': now.hour,
      'minute': now.minute,
      'timestamp': FieldValue.serverTimestamp(),
    });
  }

  /// Carga todas las entradas de hoy
  static Future<List<Map<String, dynamic>>> getTodayEntries() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return [];
    final today = todayKey();

    final snap = await FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('moods')
        .where('date', isEqualTo: today)
        .get();

    // También buscar el formato viejo (doc con ID = fecha)
    final oldDoc = await FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('moods')
        .doc(today)
        .get();

    final results = <Map<String, dynamic>>[];

    for (final doc in snap.docs) {
      results.add(doc.data());
    }
    // Más recientes primero. Se ordena aquí porque combinar el filtro por
    // fecha con orderBy exigiría un índice compuesto en Firestore.
    int minutes(Map<String, dynamic> e) =>
        (e['hour'] as int? ?? 0) * 60 + (e['minute'] as int? ?? 0);
    results.sort((a, b) => minutes(b).compareTo(minutes(a)));

    // Si hay un doc con formato viejo y no hay resultados nuevos, incluirlo
    if (oldDoc.exists && results.isEmpty) {
      results.add(oldDoc.data()!);
    }

    return results;
  }

  /// Carga optimizada: UNA sola query para obtener todos los registros del rango
  static Future<Map<String, List<MoodEntry>>> loadRangeOptimized(int days, {String? patientId}) async {
    final uid = patientId ?? FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return {};

    final startDate = DateTime.now().subtract(Duration(days: days));
    final startKey = keyFor(startDate);
    final result = <String, List<MoodEntry>>{};

    // Query 1: docs con campo 'date' (formato nuevo)
    try {
      final snap = await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('moods')
          .where('date', isGreaterThanOrEqualTo: startKey)
          .orderBy('date')
          .get();

      for (final doc in snap.docs) {
        final data = doc.data();
        if (data.containsKey('date') && data.containsKey('value')) {
          final date = data['date'] as String;
          final value = data['value'] as int;
          final hour = data['hour'] as int? ?? 0;
          final minute = data['minute'] as int? ?? 0;
          final ts = data['timestamp'] as Timestamp?;
          result.putIfAbsent(date, () => []).add(
            MoodEntry(value: value, hour: hour, minute: minute, timestamp: ts),
          );
        }
      }
    } catch (_) {}

    // Query 2: UNA sola query para TODOS los docs de la subcolección
    // (captura docs viejos cuyo ID es la fecha, sin campo 'date')
    if (result.isEmpty) {
      try {
        final allSnap = await FirebaseFirestore.instance
            .collection('users')
            .doc(uid)
            .collection('moods')
            .get();

        for (final doc in allSnap.docs) {
          final docId = doc.id;
          final data = doc.data();
          // Solo procesar docs con ID tipo fecha (YYYY-MM-DD) que no tengan campo 'date'
          if (!data.containsKey('date') &&
              data.containsKey('value') &&
              RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(docId) &&
              docId.compareTo(startKey) >= 0) {
            final v = data['value'] as int;
            final ts = data['timestamp'] as Timestamp?;
            result.putIfAbsent(docId, () => []).add(
              MoodEntry(value: v, hour: ts?.toDate().hour ?? 0, minute: ts?.toDate().minute ?? 0, timestamp: ts),
            );
          }
        }
      } catch (_) {}
    }

    // Ordenar entradas de cada día: más reciente primero
    for (final key in result.keys) {
      result[key]!.sort((a, b) {
        final aMin = a.hour * 60 + a.minute;
        final bMin = b.hour * 60 + b.minute;
        return bMin.compareTo(aMin); // Descendente: más reciente primero
      });
    }

    return result;
  }

  /// Retorna el promedio entero para una lista de entries
  static int averageOf(List<MoodEntry> entries) {
    if (entries.isEmpty) return 2;
    final avg = entries.map((e) => e.value).fold(0, (a, b) => a + b) / entries.length;
    return avg.round().clamp(0, 4);
  }
}

/// Un registro individual de ánimo con hora
class MoodEntry {
  final int value;
  final int hour;
  final int minute;
  final Timestamp? timestamp;
  const MoodEntry({required this.value, required this.hour, required this.minute, this.timestamp});

  String get timeString =>
      '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';
}

class MoodInfo {
  final int value;
  final IconData icon;
  final Color color;
  final Color light;
  final String label;
  const MoodInfo(this.value, this.icon, this.color, this.light, this.label);
}

// ─────────────────────────────────────────────────────────────────────────────
// Pantalla principal de historial de ánimo (según la captura del diseño).
// La usa el paciente y también el psicólogo para ver a un paciente.
// ─────────────────────────────────────────────────────────────────────────────
class MoodHistoryScreen extends StatefulWidget {
  final String? patientId;

  const MoodHistoryScreen({super.key, this.patientId});
  @override
  State<MoodHistoryScreen> createState() => _MoodHistoryScreenState();
}

class _MoodHistoryScreenState extends State<MoodHistoryScreen> {
  Map<String, List<MoodEntry>> _moodMap = {};
  bool _loading = true;
  DateTime _calMonth = DateTime.now();

  /// 0: semana; 1: mes.
  int _view = 0;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _loading = true);
    final data = await MoodData.loadRangeOptimized(90, patientId: widget.patientId);
    if (mounted) setState(() { _moodMap = data; _loading = false; });
  }

  /// Los siete días de esta semana, de lunes a domingo.
  List<DateTime> get _week {
    final now = DateTime.now();
    return [
      for (var i = 0; i < 7; i++)
        DateTime(now.year, now.month, now.day - (now.weekday - 1) + i),
    ];
  }

  /// Registros de la semana o del mes que se está viendo.
  List<MoodEntry> get _scope {
    if (_view == 0) {
      return [for (final d in _week) ...?_moodMap[MoodData.keyFor(d)]];
    }
    final days = DateTime(_calMonth.year, _calMonth.month + 1, 0).day;
    return [
      for (var i = 1; i <= days; i++)
        ...?_moodMap[MoodData.keyFor(
            DateTime(_calMonth.year, _calMonth.month, i))],
    ];
  }

  static double? _average(List<MoodEntry>? entries) =>
      entries == null || entries.isEmpty
          ? null
          : entries.fold<int>(0, (total, e) => total + e.value) /
              entries.length;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final side = width > 594 ? (width - 560) / 2 : patientMargin;

    return Scaffold(
      backgroundColor: patientBackground,
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          color: CalmColors.primary,
          onRefresh: _loadData,
          child: ListView(
            padding: EdgeInsets.fromLTRB(side, patientGap, side, 32),
            children: [
              _Header(isPatientView: widget.patientId != null),
              const SizedBox(height: 16),
              CalmSegmented(
                options: const ['Semana', 'Mes'],
                selected: _view,
                onChanged: (i) => setState(() => _view = i),
              ),
              const SizedBox(height: 16),
              if (_loading)
                const Padding(
                  padding: EdgeInsets.all(48),
                  child: Center(
                      child: CircularProgressIndicator(
                          color: CalmColors.primary)),
                )
              else
                ..._content(),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _content() {
    final scope = _scope;
    final average = _average(scope);
    final streak = MoodProgress.from(_moodMap, DateTime.now()).streak;

    return [
      if (_view == 0)
        PatientCard(
          padding: const EdgeInsets.fromLTRB(12, 14, 12, 12),
          child: MoodWeekChart(
            averages: [
              for (final d in _week) _average(_moodMap[MoodData.keyFor(d)]),
            ],
          ),
        )
      else
        _Calendar(
          moodMap: _moodMap,
          month: _calMonth,
          onMonthChanged: (m) => setState(() => _calMonth = m),
        ),
      const SizedBox(height: patientGap),
      IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: _Stat(
                icon: 'grafica',
                label: 'Promedio',
                value: average == null
                    ? '—'
                    : MoodData.moods[average.round().clamp(0, 4)].label,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _Stat(
                icon: 'agenda',
                label: 'Registros',
                value: '${scope.length}',
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _Stat(
                icon: 'hoja',
                label: 'Racha',
                value: '$streak ${streak == 1 ? 'día' : 'días'}',
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 24),
      Text('Registros recientes', style: patientTitle(size: 19)),
      const SizedBox(height: 12),
      _Recent(moodMap: _moodMap),
    ];
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.isPatientView});

  /// El psicólogo está viendo a un paciente.
  final bool isPatientView;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (Navigator.canPop(context)) ...[
          const CalmBackButton(),
          const SizedBox(height: 10),
        ],
        Text(
          'SEGUIMIENTO',
          style: patientSubtitle(size: 12, weight: FontWeight.w700)
              .copyWith(
                color: CalmColors.textFaint,
              ),
        ),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            isPatientView ? 'Estado del paciente' : 'Tu estado de ánimo',
            style: patientTitle(size: 28, weight: FontWeight.w700),
          ),
        ),
      ],
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.icon, required this.label, required this.value});

  final String icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return PatientCard(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PatientIconBox(icon: icon, size: 32),
          const SizedBox(height: 6),
          Text(label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: patientSubtitle(size: 13)),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(value,
                style: patientTitle(size: 19, weight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }
}

/// Registros de los últimos siete días, del más nuevo al más antiguo.
class _Recent extends StatelessWidget {
  const _Recent({required this.moodMap});

  final Map<String, List<MoodEntry>> moodMap;

  static String _day(DateTime d, int daysAgo) => switch (daysAgo) {
        0 => 'Hoy',
        1 => 'Ayer',
        _ => shortWeekdays[d.weekday - 1],
      };

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final rows = <Widget>[];

    for (var ago = 0; ago < 7; ago++) {
      final date = DateTime(now.year, now.month, now.day - ago);
      for (final entry in moodMap[MoodData.keyFor(date)] ?? <MoodEntry>[]) {
        final value = entry.value.clamp(0, 4);
        final time = DateTime(
            date.year, date.month, date.day, entry.hour, entry.minute);
        if (rows.isNotEmpty) {
          rows.add(const Divider(height: 1, color: CalmColors.border));
        }
        rows.add(
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: moodFaces[value].background,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: MoodFaceIcon(value,
                      size: 28, style: MoodFaceStyle.onWhite),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(MoodData.moods[value].label,
                          style: patientTitle(size: 15, weight: FontWeight.w700)),
                      Text('${_day(date, ago)} · ${time12(time)}',
                          style: patientSubtitle(size: 13)
                              .copyWith(color: CalmColors.textFaint)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      }
    }

    return PatientCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      child: rows.isEmpty
          ? Padding(
              padding: const EdgeInsets.symmetric(vertical: 20),
              child: Text('No hay registros en los últimos 7 días',
                  textAlign: TextAlign.center, style: patientSubtitle()),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: rows,
            ),
    );
  }
}

/// Calendario mensual con el estado promedio de cada día.
class _Calendar extends StatelessWidget {
  const _Calendar({
    required this.moodMap,
    required this.month,
    required this.onMonthChanged,
  });

  final Map<String, List<MoodEntry>> moodMap;
  final DateTime month;
  final ValueChanged<DateTime> onMonthChanged;

  @override
  Widget build(BuildContext context) {
    final firstDay = DateTime(month.year, month.month, 1);
    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    final startOffset = firstDay.weekday - 1;
    final rows = ((startOffset + daysInMonth) / 7).ceil();
    final now = DateTime.now();

    Widget navigation(String tooltip, IconData icon, int offset) => Material(
          color: CalmColors.tint,
          shape: const CircleBorder(),
          child: IconButton(
            tooltip: tooltip,
            icon: Icon(icon, color: CalmColors.primary),
            onPressed: () =>
                onMonthChanged(DateTime(month.year, month.month + offset)),
          ),
        );

    Widget cell(int day) {
      if (day < 1 || day > daysInMonth) return const SizedBox(height: 44);
      final date = DateTime(month.year, month.month, day);
      final entries = moodMap[MoodData.keyFor(date)];
      final value = entries == null ? null : MoodData.averageOf(entries);
      final isToday = DateUtils.isSameDay(date, now);

      return Container(
        height: 44,
        margin: const EdgeInsets.all(1.5),
        decoration: BoxDecoration(
          color: value == null ? null : moodFaces[value].background,
          borderRadius: BorderRadius.circular(12),
          border: isToday
              ? Border.all(color: CalmColors.primary, width: 2)
              : null,
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (value != null)
                MoodFaceIcon(value,
                    size: 22, style: MoodFaceStyle.onWhite),
              Text(
                '$day',
                style: patientSubtitle(size: value == null ? 13 : 9.5, weight: isToday ? FontWeight.w700 : FontWeight.w500),
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      children: [
        PatientCard(
          padding: const EdgeInsets.all(12),
          child: Column(
            children: [
              Row(
                children: [
                  navigation(
                      'Mes anterior', Icons.chevron_left_rounded, -1),
                  Expanded(
                    child: Text(
                      '${monthNames[month.month - 1]} ${month.year}',
                      textAlign: TextAlign.center,
                      style: patientTitle(size: 16),
                    ),
                  ),
                  navigation(
                      'Mes siguiente', Icons.chevron_right_rounded, 1),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  for (final d in const ['L', 'M', 'X', 'J', 'V', 'S', 'D'])
                    Expanded(
                      child: Text(d,
                          textAlign: TextAlign.center,
                          style: patientSubtitle(size: 12).copyWith(
                              color: CalmColors.textFaint)),
                    ),
                ],
              ),
              const SizedBox(height: 6),
              for (var row = 0; row < rows; row++)
                Row(
                  children: [
                    for (var col = 0; col < 7; col++)
                      Expanded(
                          child: cell(row * 7 + col - startOffset + 1)),
                  ],
                ),
            ],
          ),
        ),
        const SizedBox(height: patientGap),
        PatientCard(
          child: Wrap(
            alignment: WrapAlignment.center,
            spacing: 14,
            runSpacing: 8,
            children: [
              for (final mood in MoodData.moods)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    MoodFaceIcon(mood.value, size: 22),
                    const SizedBox(width: 6),
                    Text(mood.label, style: patientSubtitle(size: 12)),
                  ],
                ),
            ],
          ),
        ),
      ],
    );
  }
}
