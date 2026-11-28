// Historial de citas finalizadas y canceladas, para paciente y psicólogo.
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../models/appointment_model.dart';
import '../../theme/calm_motion.dart';
import '../../theme/calm_theme.dart';
import '../../utils/spanish_dates.dart';
import '../../widgets/calm_icon.dart';
import '../../widgets/calm_logo.dart';
import '../../widgets/calm_segmented.dart';
import '../../widgets/profile_avatar.dart';
import '../patient/patient_card.dart';
import '../psychologist/psych_widgets.dart';
import 'appointment_detail_screen.dart';
import '../../widgets/calm_ui.dart';

const Color _cancelledText = Color(0xFFB9472E);

class AppointmentHistoryScreen extends StatefulWidget {
  const AppointmentHistoryScreen({super.key});

  @override
  State<AppointmentHistoryScreen> createState() =>
      _AppointmentHistoryScreenState();
}

class _AppointmentHistoryScreenState extends State<AppointmentHistoryScreen> {
  final String? _uid = FirebaseAuth.instance.currentUser?.uid;

  /// Nulo mientras se consulta el rol.
  bool? _isPsychologist;
  Stream<QuerySnapshot<Map<String, dynamic>>>? _appointments;
  int _tab = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final uid = _uid;
    if (uid == null) return;
    final user = FirebaseFirestore.instance.collection('users').doc(uid);
    String? role;
    try {
      final doc = await user.get(const GetOptions(source: Source.cache));
      role = doc.data()?['role'] as String?;
    } catch (_) {
      // Sin copia local se pide al servidor.
    }
    if (role == null) {
      try {
        role = (await user.get()).data()?['role'] as String?;
      } catch (e) {
        debugPrint('No se pudo leer el rol: $e');
      }
    }
    if (!mounted) return;
    setState(() {
      _isPsychologist = role == 'Psicólogo';
      _listen();
    });
  }

  void _listen() {
    _appointments = FirebaseFirestore.instance
        .collection('appointments')
        .where(_isPsychologist! ? 'psychologistId' : 'patientId',
            isEqualTo: _uid)
        .snapshots(includeMetadataChanges: true);
  }

  @override
  Widget build(BuildContext context) {
    final side = psychSide(context);

    return Scaffold(
      backgroundColor: patientBackground,
      body: SafeArea(
        bottom: false,
        child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: _appointments,
          builder: (context, snapshot) => ListView(
            padding: EdgeInsets.fromLTRB(side, patientGap, side, 32),
            children: [
              _header(context),
              const SizedBox(height: 16),
              ..._content(snapshot),
            ],
          ),
        ),
      ),
    );
  }

  Widget _header(BuildContext context) {
    return Row(
      children: [
        const CalmBackButton(),
        const SizedBox(width: 14),
        Expanded(
          child: PsychTitle(
            eyebrow: (_isPsychologist ?? false) ? 'Agenda' : 'Tus sesiones',
            title: 'Historial de citas',
          ),
        ),
      ],
    );
  }

  List<Widget> _content(
    AsyncSnapshot<QuerySnapshot<Map<String, dynamic>>> snapshot,
  ) {
    if (_uid == null) {
      return const [
        _Message(
          title: 'Inicia sesión',
          text: 'Debes iniciar sesión para ver tu historial de citas.',
        ),
      ];
    }
    if (snapshot.hasError) {
      debugPrint('No se pudo cargar el historial: ${snapshot.error}');
      return [
        _Message(
          title: 'No se pudo cargar el historial',
          text: 'Revisa tu conexión e inténtalo nuevamente.',
          action: 'Reintentar',
          onAction: () => setState(_listen),
        ),
      ];
    }
    final data = snapshot.data;
    if (_isPsychologist == null || data == null) {
      return const [
        Padding(
          padding: EdgeInsets.all(40),
          child: Center(child: CalmLoader(size: 52)),
        ),
      ];
    }

    final all = _history(data);
    final done = [for (final item in all) if (!item.cancelled) item];
    final cancelled = [for (final item in all) if (item.cancelled) item];
    final shown = [all, done, cancelled][_tab];

    // Agrupadas por mes, de la más reciente a la más antigua.
    final months = <String, List<_Past>>{};
    for (final item in shown) {
      final month = '${monthNames[item.date.month - 1]} ${item.date.year}';
      (months[month] ??= []).add(item);
    }

    return [
      if (data.metadata.isFromCache) ...[
        const _OfflineNotice(),
        const SizedBox(height: patientGap),
      ],
      _Summary(done: done.length, cancelled: cancelled.length),
      const SizedBox(height: patientGap),
      CalmSegmented(
        options: const ['Todas', 'Finalizadas', 'Canceladas'],
        selected: _tab,
        onChanged: (i) => setState(() => _tab = i),
      ),
      const SizedBox(height: 8),
      if (shown.isEmpty) ...[
        const SizedBox(height: patientGap),
        _Message(
          title: const [
            'Aún no tienes historial',
            'Sin citas finalizadas',
            'Sin citas canceladas',
          ][_tab],
          text: const [
            'Las citas finalizadas o canceladas aparecerán aquí.',
            'Cuando una cita pase o se complete, la verás en esta sección.',
            'Las citas canceladas aparecerán en esta pestaña.',
          ][_tab],
        ),
      ],
      for (final (index, month) in months.entries.indexed)
        Reveal(
          key: ValueKey('$_tab-${month.key}'),
          order: index,
          child: _Month(
            title: month.key,
            items: month.value,
            isPsychologist: _isPsychologist!,
          ),
        ),
    ];
  }

  /// Solo las canceladas, las completadas y las que ya pasaron.
  List<_Past> _history(QuerySnapshot<Map<String, dynamic>> data) {
    final now = DateTime.now();
    final items = <_Past>[];

    for (final doc in data.docs) {
      final appointment = AppointmentModel.fromFirestore(doc.data(), doc.id);
      final status = appointment.status.trim().toLowerCase();
      final start = appointmentTime(doc.data());

      final cancelled = const ['cancelled', 'canceled', 'cancelada']
          .contains(status);
      final done = const ['completed', 'complete', 'finalizada']
              .contains(status) ||
          (start != null &&
              start.isBefore(now.subtract(const Duration(hours: 1))));
      if (!cancelled && !done) continue;

      items.add(_Past(
        appointment: appointment,
        start: start,
        end: appointmentTime(doc.data(), 'endTime'),
        cancelled: cancelled,
        data: {...doc.data(), 'id': doc.id},
      ));
    }
    return items..sort((a, b) => b.date.compareTo(a.date));
  }
}

class _Past {
  const _Past({
    required this.appointment,
    required this.start,
    required this.end,
    required this.cancelled,
    required this.data,
  });

  /// La cita tal como está guardada.
  final Map<String, dynamic> data;
  final AppointmentModel appointment;
  final DateTime? start;
  final DateTime? end;
  final bool cancelled;

  /// Para ordenar y agrupar; sin fecha legible, la de creación.
  DateTime get date => start ?? appointment.createdAt;

  /// "Lun 8 · 3:00 – 4:00 p. m.".
  String get when {
    final from = start;
    if (from == null) {
      return '${appointment.date} ${appointment.startTime}'.trim();
    }
    final to = end;
    final hours = to == null ? time12(from) : timeRange12(from, to);
    return '${shortWeekdays[from.weekday - 1]} ${from.day} · $hours';
  }

  bool get noShow => data['attendance'] == 'no_show';

  Map<String, dynamic> toDisplayMap() => {
        ...data,
        'id': appointment.id,
        'psychologistId': appointment.psychologistId,
        'psychologistName': appointment.psychologistName,
        'patientId': appointment.patientId,
        'patientName': appointment.patientName,
        'slotId': appointment.slotId,
        'date': appointment.date,
        'startTime': appointment.startTime,
        'endTime': appointment.endTime,
        'status': appointment.status,
        'meetingUrl': appointment.meetingUrl,
      };
}

/// Cuántas citas terminaron y cuántas se cancelaron.
class _Summary extends StatelessWidget {
  const _Summary({required this.done, required this.cancelled});

  final int done;
  final int cancelled;

  @override
  Widget build(BuildContext context) {
    Widget figure(String value, String label, Color color) => Expanded(
          child: Column(
            children: [
              CountUp(
                value,
                style: patientTitle(size: 24, weight: FontWeight.w700)
                    .copyWith(
                      color: color,
                    ),
              ),
              Text(label, style: patientSubtitle(size: 13)),
            ],
          ),
        );

    return PatientCard(
      child: IntrinsicHeight(
        child: Row(
          children: [
            figure('${done + cancelled}', 'En total', CalmColors.text),
            const VerticalDivider(width: 1, color: CalmColors.border),
            figure('$done', 'Finalizadas', CalmColors.successText),
            const VerticalDivider(width: 1, color: CalmColors.border),
            figure('$cancelled', 'Canceladas', _cancelledText),
          ],
        ),
      ),
    );
  }
}

class _Month extends StatelessWidget {
  const _Month({
    required this.title,
    required this.items,
    required this.isPsychologist,
  });

  final String title;
  final List<_Past> items;
  final bool isPsychologist;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 14, 4, 8),
          child: Text(
            title.toUpperCase(),
            style: GoogleFonts.inter(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.4,
              color: CalmColors.textFaint,
            ),
          ),
        ),
        PatientCard(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Material(
            type: MaterialType.transparency,
            child: Column(
              children: [
                for (final (index, item) in items.indexed) ...[
                  if (index > 0)
                    const Divider(
                      height: 1,
                      indent: patientPadding * 2 + 50,
                      endIndent: patientPadding,
                      color: CalmColors.border,
                    ),
                  _Row(
                    key: ValueKey(item.appointment.id),
                    item: item,
                    isPsychologist: isPsychologist,
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({super.key, required this.item, required this.isPsychologist});

  final _Past item;
  final bool isPsychologist;

  @override
  Widget build(BuildContext context) {
    final appointment = item.appointment;
    final id = isPsychologist
        ? appointment.patientId
        : appointment.psychologistId;
    final saved = isPsychologist
        ? appointment.patientName
        : appointment.psychologistName;
    final fallback = isPsychologist ? 'Paciente' : 'Psicólogo';
    final hasLink = appointment.meetingUrl?.isNotEmpty == true;

    return PatientBuilder(
      id: id,
      // Con el nombre genérico se usa el del usuario.
      name: saved.isEmpty || saved == fallback ? 'Paciente' : saved,
      builder: (context, resolved, photoUrl) {
        final name = resolved == 'Paciente' ? fallback : resolved;

        return InkWell(
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => AppointmentDetailScreen(
                appointmentData: item.toDisplayMap(),
                isPast: true,
                viewerIsPsychologist: isPsychologist,
              ),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(
                horizontal: patientPadding, vertical: 12),
            child: Row(
              children: [
                ProfileAvatar(name: name, photoUrl: photoUrl, size: 50),
                const SizedBox(width: patientPadding),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: patientTitle(size: 15, weight: FontWeight.w700),
                      ),
                      Text(item.when, style: patientSubtitle(size: 13)),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          _Status(
                            cancelled: item.cancelled,
                            noShow: item.noShow,
                          ),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const CalmIcon('video',
                                  size: 15, active: false),
                              const SizedBox(width: 4),
                              Text(
                                hasLink ? 'Con enlace' : 'Sin enlace',
                                style: patientSubtitle(size: 12)
                                    .copyWith(color: CalmColors.textFaint),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right_rounded,
                    color: CalmColors.textFaint),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _Status extends StatelessWidget {
  const _Status({required this.cancelled, required this.noShow});

  final bool cancelled;
  final bool noShow;

  @override
  Widget build(BuildContext context) => CalmPill(
        cancelled
            ? 'Cancelada'
            : noShow
                ? 'No asistió'
                : 'Finalizada',
        tone: cancelled || noShow ? CalmTone.danger : CalmTone.success,
      );
}

class _OfflineNotice extends StatelessWidget {
  const _OfflineNotice();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFF8E6D2),
        borderRadius: BorderRadius.circular(CalmRadius.field),
      ),
      child: Row(
        children: [
          const Icon(Icons.cloud_off_rounded,
              color: Color(0xFFC98443), size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Mostrando datos guardados en caché offline.',
              style: patientSubtitle(size: 13)
                  .copyWith(color: const Color(0xFF8A5A2B)),
            ),
          ),
        ],
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({
    required this.title,
    required this.text,
    this.action,
    this.onAction,
  });

  final String title;
  final String text;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => CalmStateCard(
        icon: 'reloj',
        title: title,
        text: text,
        action: action,
        onAction: onAction,
      );
}
