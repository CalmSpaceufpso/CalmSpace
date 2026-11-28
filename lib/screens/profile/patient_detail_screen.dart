// Detalle de un paciente para el psicólogo (según la captura del diseño).
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../theme/calm_motion.dart';
import '../../theme/calm_theme.dart';
import '../../utils/spanish_dates.dart';
import '../../widgets/calm_icon.dart';
import '../../widgets/calm_segmented.dart';
import '../../widgets/profile_avatar.dart';
import '../patient/patient_card.dart';
import '../psychologist/psych_widgets.dart';
import 'patient_notes_card.dart';
import 'patient_wellbeing_card.dart';
import '../../widgets/calm_ui.dart';

typedef _Appointment = Map<String, dynamic>;

/// Citas que se asoman en "Bienestar".
const int _recent = 3;

class PatientDetailScreen extends StatefulWidget {
  final String patientId;
  final String patientName;

  const PatientDetailScreen({
    super.key,
    required this.patientId,
    required this.patientName,
  });

  @override
  State<PatientDetailScreen> createState() => _PatientDetailScreenState();
}

class _PatientDetailScreenState extends State<PatientDetailScreen> {
  final String _uid = FirebaseAuth.instance.currentUser?.uid ?? '';

  late final Stream<DocumentSnapshot<Map<String, dynamic>>> _user =
      FirebaseFirestore.instance
          .collection('users')
          .doc(widget.patientId)
          .snapshots();

  /// Todas las citas con este psicólogo, incluidas las canceladas.
  late final Stream<QuerySnapshot<Map<String, dynamic>>> _appointments =
      FirebaseFirestore.instance
          .collection('appointments')
          .where('psychologistId', isEqualTo: _uid)
          .where('patientId', isEqualTo: widget.patientId)
          .snapshots();

  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final side = psychSide(context);

    return Scaffold(
      backgroundColor: patientBackground,
      body: SafeArea(
        bottom: false,
        child: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          stream: _user,
          builder: (context, user) =>
              StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: _appointments,
            builder: (context, appointments) {
              // Más recientes primero.
              final list = appointments.data == null
                  ? null
                  : ([for (final d in appointments.data!.docs) d.data()]
                    ..sort((a, b) => _startOf(b).compareTo(_startOf(a))));

              return ListView(
                padding:
                    EdgeInsets.fromLTRB(side, patientGap, side, 32),
                children: Reveal.all([
                  Align(
                    alignment: Alignment.centerLeft,
                    child: const CalmBackButton(),
                  ),
                  const SizedBox(height: 12),
                  _header(user.data?.data(), list),
                  const SizedBox(height: 16),
                  _messageButton(),
                  const SizedBox(height: 14),
                  CalmSegmented(
                    options: const ['Bienestar', 'Citas', 'Notas'],
                    selected: _tab,
                    onChanged: (i) => setState(() => _tab = i),
                  ),
                  const SizedBox(height: 16),
                  ..._content(list, appointments.hasError),
                  const SizedBox(height: 22),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const CalmIcon('candado', size: 16, active: false),
                      const SizedBox(width: 6),
                      Text('Información confidencial',
                          style: patientSubtitle(size: 13)
                              .copyWith(color: CalmColors.textFaint)),
                    ],
                  ),
                ]),
              );
            },
          ),
        ),
      ),
    );
  }

  static DateTime _startOf(_Appointment data) =>
      appointmentTime(data) ?? DateTime(1970);

  /// Años cumplidos, de `age` o de la fecha "DD / MM / AAAA"; nulo sin datos.
  static int? _age(Map<String, dynamic>? data) {
    final saved = data?['age'];
    if (saved is int) return saved;
    final parts = '${data?['birthDate'] ?? ''}'.split('/');
    if (parts.length != 3) return null;
    final day = int.tryParse(parts[0].trim());
    final month = int.tryParse(parts[1].trim());
    final year = int.tryParse(parts[2].trim());
    if (day == null || month == null || year == null) return null;
    final now = DateTime.now();
    final pending = now.month < month || (now.month == month && now.day < day);
    return now.year - year - (pending ? 1 : 0);
  }

  Widget _header(Map<String, dynamic>? data, List<_Appointment>? list) {
    final real = data?['name'] as String? ?? '';
    final generic =
        widget.patientName.isEmpty || widget.patientName == 'Paciente';
    final name = generic && real.isNotEmpty ? real : widget.patientName;
    final interests = data?['interests'];

    final first = list
        ?.where((a) => a['status'] != 'cancelled' && appointmentTime(a) != null)
        .lastOrNull;
    final since = first == null ? null : _startOf(first);
    final age = _age(data);
    final facts = [
      if (age != null) '$age años',
      if (since != null)
        'Paciente desde ${shortMonths[since.month - 1].toLowerCase()} '
            '${since.year}',
    ].join(' · ');

    return Row(
      children: [
        ProfileAvatar(
          name: name,
          photoUrl: data?['photoUrl'] as String?,
          size: 86,
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                name,
                style: patientTitle(size: 22, weight: FontWeight.w700),
              ),
              if (facts.isNotEmpty)
                Text(facts, style: patientSubtitle(size: 13)),
              if (interests is List && interests.isNotEmpty) ...[
                const SizedBox(height: 8),
                TagWrap(interests.whereType<String>().toList()),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _messageButton() {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: calmPrimaryGradient,
        borderRadius: BorderRadius.circular(CalmRadius.button),
        boxShadow: CalmShadows.button,
      ),
      child: FilledButton(
        onPressed: () => openPatientChat(
          context,
          uid: _uid,
          patientId: widget.patientId,
        ),
        style: FilledButton.styleFrom(
          backgroundColor: Colors.transparent,
          shadowColor: Colors.transparent,
          minimumSize: const Size.fromHeight(48),
          shape: const StadiumBorder(),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const CalmIcon('mensajes', size: 22, color: Colors.white),
            const SizedBox(width: 10),
            Text(
              'Enviar mensaje',
              style: GoogleFonts.inter(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _content(List<_Appointment>? list, bool failed) {
    final history = _History(
      appointments: _tab == 1 ? list : list?.take(_recent).toList(),
      failed: failed,
      onSeeAll: _tab == 0 && (list?.length ?? 0) > _recent
          ? () => setState(() => _tab = 1)
          : null,
    );

    return switch (_tab) {
      1 => [history],
      2 => [NotesCard(psychId: _uid, patientId: widget.patientId)],
      _ => [
          WellbeingCard(patientId: widget.patientId),
          const SizedBox(height: patientGap),
          NotesCard(
            psychId: _uid,
            patientId: widget.patientId,
            onSeeAll: () => setState(() => _tab = 2),
          ),
          const SizedBox(height: patientGap),
          history,
        ],
    };
  }
}

class _History extends StatelessWidget {
  const _History({
    required this.appointments,
    required this.failed,
    required this.onSeeAll,
  });

  /// Nulo mientras cargan.
  final List<_Appointment>? appointments;
  final bool failed;
  final VoidCallback? onSeeAll;

  @override
  Widget build(BuildContext context) {
    final list = appointments;

    return PatientCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const PatientIconBox(icon: 'agenda'),
              const SizedBox(width: 12),
              Expanded(
                child: Text('Historial de citas',
                    style: patientTitle(size: 16)),
              ),
              if (onSeeAll != null)
                TextButton(
                    onPressed: onSeeAll, child: const Text('Ver todas')),
            ],
          ),
          const SizedBox(height: 8),
          if (failed)
            Text('No se pudieron cargar las citas.', style: patientSubtitle())
          else if (list == null)
            CalmSkeletonList(rows: 3, framed: false)
          else if (list.isEmpty)
            Text('No hay citas registradas.', style: patientSubtitle())
          else
            for (final (index, data) in list.indexed)
              _HistoryRow(
                data: data,
                isFirst: index == 0,
                isLast: index == list.length - 1,
              ),
        ],
      ),
    );
  }
}

class _HistoryRow extends StatelessWidget {
  const _HistoryRow({
    required this.data,
    required this.isFirst,
    required this.isLast,
  });

  final _Appointment data;
  final bool isFirst;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final start = appointmentTime(data);
    final end = appointmentTime(data, 'endTime');
    final now = DateTime.now();

    final date = start == null
        ? '${data['date'] ?? ''}'
        : '${shortWeekdays[start.weekday - 1]}, ${start.day} '
            '${shortMonths[start.month - 1].toLowerCase()}'
            '${start.year == now.year ? '' : ' ${start.year}'}';
    final minutes = start != null && end != null && end.isAfter(start)
        ? ' · ${end.difference(start).inMinutes} min'
        : '';

    final cancelled = data['status'] == 'cancelled';
    final done = start != null &&
        !(end ?? start.add(const Duration(hours: 1))).isAfter(now);
    final (label, tone) = cancelled
        ? ('Cancelada', CalmTone.danger)
        : done && data['attendance'] == 'no_show'
            ? ('No asistió', CalmTone.danger)
            : done
                ? ('Completada', CalmTone.success)
                : ('Confirmada', CalmTone.scheduled);
    final background = tone.background;
    final foreground = tone.foreground;

    return SizedBox(
      height: 40,
      child: Row(
        children: [
          // Punto de la línea de tiempo.
          SizedBox(
            width: 24,
            height: 40,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Positioned(
                  top: isFirst ? 20 : 0,
                  bottom: isLast ? 20 : 0,
                  child: Container(width: 2, color: const Color(0xFFD3DFF5)),
                ),
                Container(
                  width: 9,
                  height: 9,
                  decoration: const BoxDecoration(
                      color: CalmColors.primary, shape: BoxShape.circle),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text.rich(
              TextSpan(
                text: date,
                children: [
                  TextSpan(
                    text: minutes,
                    style: const TextStyle(color: CalmColors.textFaint),
                  ),
                ],
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: patientTitle(size: 13, weight: FontWeight.w500),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: background,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (label == 'Completada') ...[
                  CalmIcon('check', size: 14, color: foreground),
                  const SizedBox(width: 4),
                ],
                Text(
                  label,
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: foreground,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
