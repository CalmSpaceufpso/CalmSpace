// "Mis citas" del paciente (según la captura del diseño).
// El psicólogo usa AgendaScreen.
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../theme/calm_motion.dart';
import '../../theme/calm_theme.dart';
import '../../utils/open_meeting.dart';
import '../../utils/spanish_dates.dart';
import '../../widgets/calm_icon.dart';
import '../../widgets/calm_segmented.dart';
import '../../widgets/profile_avatar.dart';
import '../appointments/appointment_detail_screen.dart';
import '../appointments/appointment_history_screen.dart';
import 'patient_card.dart';
import '../../widgets/calm_ui.dart';

/// Sesiones pasadas que se asoman bajo las próximas.
const int _recentHistory = 3;

typedef _Appointment = Map<String, dynamic>;

class PatientAgendaScreen extends StatefulWidget {
  const PatientAgendaScreen({super.key, required this.onSchedule});

  /// Lleva a buscar psicólogo, desde donde se agenda.
  final VoidCallback onSchedule;

  @override
  State<PatientAgendaScreen> createState() => _PatientAgendaScreenState();
}

class _PatientAgendaScreenState extends State<PatientAgendaScreen> {
  final String? _uid = FirebaseAuth.instance.currentUser?.uid;

  late final Stream<QuerySnapshot<Map<String, dynamic>>> _appointments =
      FirebaseFirestore.instance
          .collection('appointments')
          .where('patientId', isEqualTo: _uid)
          .where('status', isEqualTo: 'scheduled')
          .snapshots();

  int _tab = 0;

  /// Separa y ordena igual que la agenda anterior: pasada una hora del inicio,
  /// la cita cuenta como pasada.
  static ({List<_Appointment> upcoming, List<_Appointment> past}) _split(
    List<_Appointment> all,
  ) {
    final limit = DateTime.now().subtract(const Duration(hours: 1));
    final upcoming = <_Appointment>[];
    final past = <_Appointment>[];
    for (final data in all) {
      final time = appointmentTime(data);
      (time != null && time.isBefore(limit) ? past : upcoming).add(data);
    }
    DateTime at(_Appointment a) => appointmentTime(a) ?? DateTime.now();
    upcoming.sort((a, b) => at(a).compareTo(at(b)));
    past.sort((a, b) => at(b).compareTo(at(a)));
    return (upcoming: upcoming, past: past);
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final side = width > 594 ? (width - 560) / 2 : patientMargin;

    return Scaffold(
      backgroundColor: patientBackground,
      body: SafeArea(
        bottom: false,
        child: _uid == null
            ? const Center(
                child: Text('Debes iniciar sesión para ver tu agenda.'))
            : StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: _appointments,
                builder: (context, snapshot) => ListView(
                  padding:
                      EdgeInsets.fromLTRB(side, patientGap, side, 32),
                  children: [
                    _Header(onSchedule: widget.onSchedule),
                    const SizedBox(height: 16),
                    CalmSegmented(
                      options: const ['Próximas', 'Pasadas'],
                      selected: _tab,
                      onChanged: (i) => setState(() => _tab = i),
                    ),
                    const SizedBox(height: 18),
                    ...Reveal.all(_content(snapshot)),
                  ],
                ),
              ),
      ),
    );
  }

  List<Widget> _content(
    AsyncSnapshot<QuerySnapshot<Map<String, dynamic>>> snapshot,
  ) {
    if (snapshot.hasError) {
      return const [_Empty(text: 'Ocurrió un error al cargar las citas.')];
    }
    if (!snapshot.hasData) {
      return const [
        CalmSkeletonList(rows: 3),
      ];
    }

    final list = _split([for (final d in snapshot.data!.docs) d.data()]);

    if (_tab == 1) {
      return list.past.isEmpty
          ? const [_Empty(text: 'No tienes historial de citas')]
          : [const _SectionTitle(), ..._spaced(list.past, _past)];
    }

    return [
      if (list.upcoming.isEmpty)
        _Empty(
          text: 'No tienes citas próximas',
          onSchedule: widget.onSchedule,
        )
      else ...[
        _NextSession(
          key: ValueKey(_keyOf(list.upcoming.first)),
          data: list.upcoming.first,
        ),
        if (list.upcoming.length > 1) ...[
          const SizedBox(height: patientGap),
          ..._spaced(
            list.upcoming.skip(1).toList(),
            (data) => _SessionCard(data: data, isPast: false),
          ),
        ],
      ],
      if (list.past.isNotEmpty) ...[
        const SizedBox(height: 24),
        const _SectionTitle(),
        ..._spaced(list.past.take(_recentHistory).toList(), _past),
      ],
    ];
  }

  static String _keyOf(_Appointment a) =>
      '${a['psychologistId']}-${a['date']}-${a['startTime']}';

  static Widget _past(_Appointment data) =>
      _SessionCard(data: data, isPast: true);

  static List<Widget> _spaced(
    List<_Appointment> list,
    Widget Function(_Appointment) build,
  ) =>
      [
        for (final (index, data) in list.indexed) ...[
          if (index > 0) const SizedBox(height: patientGap),
          build(data),
        ],
      ];
}

void _openDetail(BuildContext context, _Appointment data, bool isPast) =>
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) =>
            AppointmentDetailScreen(appointmentData: data, isPast: isPast),
      ),
    );

class _Header extends StatelessWidget {
  const _Header({required this.onSchedule});

  final VoidCallback onSchedule;

  @override
  Widget build(BuildContext context) {
    Widget circle(String tooltip, Widget icon, VoidCallback onTap) =>
        Material(
          color: CalmColors.tint,
          shape: const CircleBorder(),
          child: IconButton(tooltip: tooltip, icon: icon, onPressed: onTap),
        );

    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'TUS SESIONES',
                style: GoogleFonts.inter(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: CalmColors.textFaint,
                ),
              ),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  'Mis citas',
                  style: patientTitle(size: 28, weight: FontWeight.w700)
                      .copyWith(
                        height: 1.2,
                      ),
                ),
              ),
            ],
          ),
        ),
        circle(
          'Historial de citas',
          const CalmIcon('reloj', size: 22),
          () => Navigator.push(
            context,
            MaterialPageRoute(
                builder: (_) => const AppointmentHistoryScreen()),
          ),
        ),
        const SizedBox(width: 8),
        circle('Agendar cita', const CalmIcon('mas', size: 24), onSchedule),
      ],
    );
  }
}

/// Tarjeta azul de la sesión más cercana.
class _NextSession extends StatefulWidget {
  const _NextSession({super.key, required this.data});

  final _Appointment data;

  @override
  State<_NextSession> createState() => _NextSessionState();
}

class _NextSessionState extends State<_NextSession> {
  /// Foto y especialidad están en el documento del psicólogo.
  late final Future<Map<String, dynamic>?> _psychologist = _load();

  Future<Map<String, dynamic>?> _load() async {
    final id = widget.data['psychologistId'] as String?;
    if (id == null || id.isEmpty) return null;
    try {
      final doc =
          await FirebaseFirestore.instance.collection('users').doc(id).get();
      return doc.data();
    } catch (_) {
      return null;
    }
  }

  String get _when {
    final start = appointmentTime(widget.data);
    if (start == null) {
      return '${widget.data['date'] ?? ''} · '
          '${widget.data['startTime'] ?? ''}';
    }
    return '${shortWeekdays[start.weekday - 1]} ${start.day} de '
        '${shortMonths[start.month - 1]} · ${time12(start)}';
  }

  @override
  Widget build(BuildContext context) {
    final name = widget.data['psychologistName'] as String? ?? 'Psicólogo';
    const soft = CalmColors.onHeroSoft;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(CalmRadius.card),
        gradient: calmCardGradient,
        boxShadow: CalmShadows.button,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                'Próxima sesión',
                style: GoogleFonts.inter(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          FutureBuilder<Map<String, dynamic>?>(
            future: _psychologist,
            builder: (context, snapshot) {
              final specialty =
                  snapshot.data?['specialty'] as String? ?? '';
              return Row(
                children: [
                  ProfileAvatar(
                    name: name,
                    photoUrl: snapshot.data?['photoUrl'] as String?,
                    size: 76,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
                          style: patientTitle(size: 17, weight: FontWeight.w700)
                              .copyWith(
                                color: Colors.white,
                              ),
                        ),
                        if (specialty.isNotEmpty)
                          Text(specialty,
                              style: patientSubtitle(size: 13)
                                  .copyWith(color: soft)),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            const CalmIcon('agenda', size: 14, color: soft),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(_when,
                                  style: patientSubtitle(size: 13)
                                      .copyWith(color: soft)),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 12),
          Wrap(
            alignment: WrapAlignment.end,
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: () => openMeeting(
                    context, widget.data['meetingUrl'] as String?),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  backgroundColor: Colors.white.withValues(alpha: 0.18),
                  side: BorderSide(
                      color: Colors.white.withValues(alpha: 0.35),
                      width: 1.5),
                  minimumSize: const Size(0, 40),
                ),
                icon: const CalmIcon('video', size: 18, color: Colors.white),
                label: Text('Unirse a la sesión',
                    style: GoogleFonts.inter(
                        fontSize: 13, fontWeight: FontWeight.w700)),
              ),
              FilledButton(
                onPressed: () => _openDetail(context, widget.data, false),
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: CalmColors.text,
                  minimumSize: const Size(0, 40),
                ),
                child: Text('Ver detalle  ›',
                    style: GoogleFonts.inter(
                        fontSize: 13, fontWeight: FontWeight.w700)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          const PatientIconBox(icon: 'reloj', size: 32),
          const SizedBox(width: 10),
          Expanded(
            child: Text('Historial de sesiones',
                style: patientTitle(size: 16)),
          ),
        ],
      ),
    );
  }
}

/// Fila con la fecha en grande: sesiones pasadas y siguientes próximas.
class _SessionCard extends StatelessWidget {
  const _SessionCard({required this.data, required this.isPast});

  final _Appointment data;
  final bool isPast;

  String get _hours {
    final start = appointmentTime(data);
    if (start == null) return '${data['startTime'] ?? ''}';
    final end = appointmentTime(data, 'endTime');
    return end == null ? time12(start) : timeRange12(start, end);
  }

  @override
  Widget build(BuildContext context) {
    final date = appointmentTime(data);
    final name = data['psychologistName'] as String? ?? 'Psicólogo';

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _openDetail(context, data, isPast),
      child: PatientCard(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 52,
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  decoration: BoxDecoration(
                    color: CalmColors.tint,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Column(
                      children: [
                        Text(
                          date == null
                              ? '--'
                              : date.day.toString().padLeft(2, '0'),
                          style: patientTitle(size: 19, weight: FontWeight.w700),
                        ),
                        Text(
                          date == null
                              ? ''
                              : shortMonths[date.month - 1].toUpperCase(),
                          style: patientSubtitle(size: 11, weight: FontWeight.w700),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(name,
                          style: patientTitle(size: 15, weight: FontWeight.w700)),
                      Text(_hours,
                          style: patientSubtitle(size: 13)
                              .copyWith(color: CalmColors.textFaint)),
                    ],
                  ),
                ),
                if (isPast) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: CalmColors.tint,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    // La app no sabe si la sesión se realizó.
                    child: Text(
                      'Finalizada',
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: CalmColors.primary,
                      ),
                    ),
                  ),
                ],
              ],
            ),
            if (!isPast) ...[
              const SizedBox(height: 8),
              Wrap(
                alignment: WrapAlignment.end,
                spacing: 8,
                children: [
                  PatientButton(
                    label: 'Unirse',
                    compact: true,
                    onPressed: () =>
                        openMeeting(context, data['meetingUrl'] as String?),
                  ),
                  PatientButton(
                    label: 'Ver detalle',
                    compact: true,
                    onPressed: () => _openDetail(context, data, false),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty({required this.text, this.onSchedule});

  final String text;
  final VoidCallback? onSchedule;

  @override
  Widget build(BuildContext context) {
    return PatientCard(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          const PatientIconBox(icon: 'agenda', size: 52),
          const SizedBox(height: 12),
          Text(text,
              textAlign: TextAlign.center, style: patientTitle(size: 15)),
          if (onSchedule != null) ...[
            const SizedBox(height: 14),
            PatientButton(label: 'Agendar cita', onPressed: onSchedule!),
          ],
        ],
      ),
    );
  }
}
