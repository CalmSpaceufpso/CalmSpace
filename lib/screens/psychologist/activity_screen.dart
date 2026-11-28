// "Tu actividad" del psicólogo (según la captura del diseño).
import 'dart:math' as math;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../theme/calm_motion.dart';
import '../../theme/calm_theme.dart';
import '../../widgets/calm_icon.dart';
import '../../widgets/calm_segmented.dart';
import '../mood/mood_history_screen.dart';
import '../patient/patient_card.dart';
import 'activity_stats.dart';
import 'psych_data.dart';
import 'psych_widgets.dart';
import '../../widgets/calm_ui.dart';

const Color _green = Color(0xFF14806A);
const Color _greenSoft = Color(0xFFD5F1EC);

/// Colores de cada estado en la barra de ánimo, de "Muy mal" a "Excelente".
const List<Color> _moodColors = [
  Color(0xFFD4693F),
  Color(0xFFF29A4A),
  Color(0xFFB5ADEB),
  Color(0xFFA8E8DF),
  Color(0xFF2F6FEF),
];

class ActivityScreen extends StatefulWidget {
  const ActivityScreen({super.key, required this.uid});

  final String uid;

  @override
  State<ActivityScreen> createState() => _ActivityScreenState();
}

class _ActivityScreenState extends State<ActivityScreen> {
  late final Stream<List<Visit>> _visits = psychologistVisits(widget.uid);
  late final Stream<DocumentSnapshot<Map<String, dynamic>>> _user =
      FirebaseFirestore.instance
          .collection('users')
          .doc(widget.uid)
          .snapshots();

  ActivityPeriod _period = ActivityPeriod.week;

  @override
  Widget build(BuildContext context) {
    final side = psychSide(context);

    return Scaffold(
      backgroundColor: patientBackground,
      body: SafeArea(
        bottom: false,
        child: StreamBuilder<List<Visit>>(
          stream: _visits,
          builder: (context, snapshot) => ListView(
            padding: EdgeInsets.fromLTRB(side, patientGap, side, 32),
            children: [
              Row(
                children: [
                  const CalmBackButton(),
                  const SizedBox(width: 14),
                  const Expanded(
                    child: PsychTitle(
                        eyebrow: 'Resumen', title: 'Tu actividad'),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              CalmSegmented(
                options: [for (final p in ActivityPeriod.values) p.label],
                selected: _period.index,
                onChanged: (i) =>
                    setState(() => _period = ActivityPeriod.values[i]),
              ),
              const SizedBox(height: 16),
              ...Reveal.all(_content(snapshot)),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _content(AsyncSnapshot<List<Visit>> snapshot) {
    if (snapshot.hasError) {
      debugPrint('No se pudo cargar la actividad: ${snapshot.error}');
      return [
        PatientCard(
          child: Text('No se pudo cargar tu actividad.',
              textAlign: TextAlign.center, style: patientSubtitle()),
        ),
      ];
    }
    final visits = snapshot.data;
    if (visits == null) {
      return const [
        CalmSkeletonList(rows: 4),
      ];
    }

    final activity = Activity.from(visits, _period, DateTime.now());
    final now = activity.current, before = activity.previous;
    final patientIds = [for (final p in patientsFrom(visits)) p.id];

    return [
      _pair(
        _Metric(
          // No hay un icono propio de grupo.
          icon: const Icon(Icons.group_outlined, color: CalmColors.primary),
          label: 'Pacientes activos',
          value: '${now.patients}',
          change: _Change.count(now.patients, before.patients),
        ),
        _Metric(
          icon: const CalmIcon('agenda'),
          label: 'Citas completadas',
          value: '${now.sessions}',
          change: _Change.percent(now.sessions, before.sessions,
              color: CalmColors.primary, soft: CalmColors.tint),
        ),
      ),
      const SizedBox(height: 10),
      _pair(
        _rating(),
        _Metric(
          icon: const CalmIcon('reloj'),
          label: 'Horas de atención',
          value: '${_hours(now.hours)} h',
          change: _Change.percent(now.minutes, before.minutes),
        ),
      ),
      const SizedBox(height: patientGap),
      _BarsCard(
        title: switch (_period) {
          ActivityPeriod.week => 'Citas por día',
          ActivityPeriod.month => 'Citas por semana',
          ActivityPeriod.year => 'Citas por mes',
        },
        bars: activity.bars,
      ),
      const SizedBox(height: patientGap),
      _MoodCard(
        key: ValueKey('${_period.name}-${patientIds.join(',')}'),
        patientIds: patientIds,
        from: _period.start(DateTime.now()),
      ),
      const SizedBox(height: 12),
      Text(
        'Comparado con el periodo anterior hasta este mismo momento.',
        textAlign: TextAlign.center,
        style: patientSubtitle(size: 12).copyWith(color: CalmColors.textFaint),
      ),
    ];
  }

  /// 4.5 → "4,5"; 8.0 → "8".
  static String _hours(double hours) => hours == hours.roundToDouble()
      ? '${hours.round()}'
      : hours.toStringAsFixed(1).replaceAll('.', ',');

  Widget _pair(Widget left, Widget right) => IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(child: left),
            const SizedBox(width: 10),
            Expanded(child: right),
          ],
        ),
      );

  /// La calificación guardada; no hay historial para compararla.
  Widget _rating() {
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: _user,
      builder: (context, snapshot) {
        final rating =
            (snapshot.data?.data()?['rating'] as num?)?.toDouble() ?? 0;
        return _Metric(
          icon: const CalmIcon('estrella'),
          label: 'Calificación',
          value: rating > 0 ? '${rating.toStringAsFixed(1)} ★' : '–',
          note: rating > 0 ? null : 'Sin calificaciones',
        );
      },
    );
  }
}

/// Diferencia con el periodo anterior.
class _Change {
  const _Change(this.text, this.up, this.color, this.soft);

  final String text;
  final bool up;
  final Color color;
  final Color soft;

  static _Change? count(int now, int before) {
    if (now == before) return null;
    final difference = now - before;
    return _of(difference > 0 ? '+$difference' : '$difference',
        difference > 0, _green, _greenSoft);
  }

  /// Sin datos anteriores no hay porcentaje.
  static _Change? percent(
    int now,
    int before, {
    Color color = _green,
    Color soft = _greenSoft,
  }) {
    if (before == 0 || now == before) return null;
    final value = ((now - before) * 100 / before).round();
    return _of(value > 0 ? '+$value%' : '$value%', value > 0, color, soft);
  }

  static _Change _of(String text, bool up, Color color, Color soft) => up
      ? _Change(text, true, color, soft)
      : _Change(
          text, false, const Color(0xFFB9472E), const Color(0xFFFADFD9));
}

class _Metric extends StatelessWidget {
  const _Metric({
    required this.icon,
    required this.label,
    required this.value,
    this.change,
    this.note,
  });

  final Widget icon;
  final String label;
  final String value;
  final _Change? change;
  final String? note;

  @override
  Widget build(BuildContext context) {
    final difference = change;

    return PatientCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: CalmColors.tint,
              borderRadius: BorderRadius.circular(CalmRadius.iconBox),
            ),
            child: icon,
          ),
          const SizedBox(height: 6),
          Text(label, style: patientSubtitle(size: 13)),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: CountUp(
              value,
              style: patientTitle(size: 28, weight: FontWeight.w700),
            ),
          ),
          if (note != null)
            Text(note!,
                style: patientSubtitle(size: 12)
                    .copyWith(color: CalmColors.textFaint)),
          if (difference != null) ...[
            const SizedBox(height: 4),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
              decoration: BoxDecoration(
                color: difference.soft,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    difference.up
                        ? Icons.north_east_rounded
                        : Icons.south_east_rounded,
                    size: 13,
                    color: difference.color,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    difference.text,
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: difference.color,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _CardHeader extends StatelessWidget {
  const _CardHeader({required this.icon, required this.title});

  final Widget icon;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 36,
          height: 36,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: CalmColors.tint,
            borderRadius: BorderRadius.circular(CalmRadius.iconBox),
          ),
          child: icon,
        ),
        const SizedBox(width: 12),
        Expanded(child: Text(title, style: patientTitle(size: 16))),
      ],
    );
  }
}

class _BarsCard extends StatelessWidget {
  const _BarsCard({required this.title, required this.bars});

  final String title;
  final List<(String, int)> bars;

  @override
  Widget build(BuildContext context) {
    return PatientCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _CardHeader(
              icon: const CalmIcon('grafica', size: 20), title: title),
          const SizedBox(height: 14),
          Semantics(
            label: [for (final (name, value) in bars) '$name: $value']
                .join(', '),
            child: SizedBox(
              height: 170,
              child: TweenAnimationBuilder<double>(
                // Vuelven a crecer al cambiar de periodo.
                key: ValueKey(bars.join()),
                tween: Tween(
                    begin: CalmMotion.reduced(context) ? 1.0 : 0.0, end: 1),
                duration: const Duration(milliseconds: 800),
                curve: CalmMotion.ease,
                builder: (context, grow, _) =>
                    CustomPaint(painter: _BarsPainter(bars, grow)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BarsPainter extends CustomPainter {
  const _BarsPainter(this.bars, this.grow);

  final List<(String, int)> bars;

  /// De 0 a 1 mientras las barras crecen.
  final double grow;

  void _text(
    Canvas canvas,
    String text,
    Offset center, {
    double size = 11.5,
    Color color = CalmColors.textFaint,
    FontWeight weight = FontWeight.w500,
  }) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: GoogleFonts.inter(
            fontSize: size, color: color, fontWeight: weight),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    painter.paint(
        canvas, center - Offset(painter.width / 2, painter.height / 2));
    painter.dispose();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final highest = bars.fold(0, (most, bar) => math.max(most, bar.$2));
    // Tres divisiones con números enteros.
    final step = math.max(1, (highest / 3).ceil());
    final top = step * 3;

    const left = 26.0, above = 18.0, below = 20.0;
    final base = size.height - below;
    double y(num value) => base - (base - above) * value / top;

    final grid = Paint()
      ..color = CalmColors.border
      ..strokeWidth = 1;
    for (var i = 0; i <= 3; i++) {
      final at = y(step * i);
      canvas.drawLine(Offset(left, at), Offset(size.width, at), grid);
      _text(canvas, '${step * i}', Offset(10, at));
    }

    final slot = (size.width - left) / bars.length;
    final width = math.min(30.0, slot * 0.62);
    final marked = bars.indexWhere((bar) => bar.$2 == highest);

    for (final (index, (name, value)) in bars.indexed) {
      final x = left + slot * (index + 0.5);
      final isTop = highest > 0 && index == marked;
      if (value > 0) {
        canvas.drawRRect(
          RRect.fromLTRBR(
              x - width / 2, y(value * grow), x + width / 2, base,
              const Radius.circular(8)),
          Paint()
            ..color = isTop ? CalmColors.primary : const Color(0xFFC9D8F8),
        );
      }
      if (isTop) {
        _text(canvas, '$value', Offset(x, y(value * grow) - 9),
            size: 13, color: CalmColors.text, weight: FontWeight.w700);
      }
      _text(canvas, name, Offset(x, base + 12));
    }
  }

  @override
  bool shouldRepaint(_BarsPainter old) =>
      old.bars != bars || old.grow != grow;
}

/// Reparto de los registros de ánimo de los pacientes desde [from].
class _MoodCard extends StatefulWidget {
  const _MoodCard({super.key, required this.patientIds, required this.from});

  final List<String> patientIds;
  final DateTime from;

  @override
  State<_MoodCard> createState() => _MoodCardState();
}

class _MoodCardState extends State<_MoodCard> {
  late final Future<List<int>> _counts = _load();

  /// Cuántos registros hay de cada estado.
  Future<List<int>> _load() async {
    final days = DateTime.now().difference(widget.from).inDays;
    final first = MoodData.keyFor(widget.from);
    final all = await Future.wait([
      for (final id in widget.patientIds)
        MoodData.loadRangeOptimized(days, patientId: id),
    ]);

    final counts = List<int>.filled(_moodColors.length, 0);
    for (final patient in all) {
      for (final day in patient.entries) {
        if (day.key.compareTo(first) < 0) continue;
        for (final entry in day.value) {
          if (entry.value >= 0 && entry.value < counts.length) {
            counts[entry.value]++;
          }
        }
      }
    }
    return counts;
  }

  @override
  Widget build(BuildContext context) {
    return PatientCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _CardHeader(
            icon: Icon(Icons.sentiment_satisfied_alt_outlined,
                size: 22, color: CalmColors.primary),
            title: 'Ánimo de tus pacientes',
          ),
          const SizedBox(height: 14),
          FutureBuilder<List<int>>(
            future: _counts,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Text('No se pudieron cargar los registros.',
                    style: patientSubtitle());
              }
              final counts = snapshot.data;
              if (counts == null) {
                return const Center(
                  child:
                      CircularProgressIndicator(color: CalmColors.primary),
                );
              }
              final total = counts.fold(0, (all, c) => all + c);
              if (total == 0) {
                return Text('Sin registros en este periodo.',
                    style: patientSubtitle());
              }
              return _distribution(counts, total);
            },
          ),
        ],
      ),
    );
  }

  Widget _distribution(List<int> counts, int total) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: SizedBox(
            height: 20,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (index, count) in counts.indexed)
                  if (count > 0)
                    Expanded(
                      flex: count,
                      child: ColoredBox(color: _moodColors[index]),
                    ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 16,
          runSpacing: 8,
          children: [
            for (final (index, count) in counts.indexed)
              Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: CircleAvatar(
                        radius: 5, backgroundColor: _moodColors[index]),
                  ),
                  const SizedBox(width: 6),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(MoodData.moods[index].label,
                          style: patientTitle(size: 13, weight: FontWeight.w500)),
                      Text('${(count * 100 / total).round()}%',
                          style: patientSubtitle(size: 13)),
                    ],
                  ),
                ],
              ),
          ],
        ),
      ],
    );
  }
}
