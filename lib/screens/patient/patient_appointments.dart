// Próximas citas del paciente.
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../appointments/appointment_detail_screen.dart';
import '../auth/widgets/auth_widgets.dart';
import 'patient_card.dart';
import '../../widgets/calm_icon.dart';
import '../../theme/calm_theme.dart';
import '../../widgets/calm_ui.dart';
import '../../widgets/profile_avatar.dart';

/// Muestra la próxima cita; deslizando se ven hasta dos más.
class NextAppointmentCard extends StatefulWidget {
  const NextAppointmentCard({super.key, required this.onSchedule});

  /// Lleva a buscar psicólogo, desde donde se agenda.
  final VoidCallback onSchedule;

  @override
  State<NextAppointmentCard> createState() => _NextAppointmentCardState();
}

class _NextAppointmentCardState extends State<NextAppointmentCard> {
  final String? _uid = FirebaseAuth.instance.currentUser?.uid;

  late final Stream<QuerySnapshot<Map<String, dynamic>>> _appointments =
      FirebaseFirestore.instance
          .collection('appointments')
          .where('patientId', isEqualTo: _uid)
          .where('status', isEqualTo: 'scheduled')
          .snapshots();

  static DateTime? _dateTime(Map<String, dynamic> data) =>
      DateTime.tryParse('${data['date'] ?? ''} ${data['startTime'] ?? ''}:00');

  /// Descarta las pasadas, ordena por fecha y deja como máximo tres.
  static List<Map<String, dynamic>> _upcoming(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
  ) {
    final limit = DateTime.now().subtract(const Duration(hours: 1));
    final list = [
      for (final doc in docs)
        if (_dateTime(doc.data())?.isBefore(limit) != true) doc.data(),
    ]..sort((a, b) => (_dateTime(a) ?? DateTime.now())
        .compareTo(_dateTime(b) ?? DateTime.now()));
    return list.take(3).toList();
  }

  @override
  Widget build(BuildContext context) {
    if (_uid == null) return const SizedBox.shrink();

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _appointments,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const _CompactCard(text: 'No pudimos cargar tus citas');
        }
        if (!snapshot.hasData) {
          return const CalmSkeletonList(rows: 1);
        }

        final list = _upcoming(snapshot.data!.docs);
        if (list.isEmpty) {
          return _CompactCard(
            text: 'Aún no tienes citas',
            onSchedule: widget.onSchedule,
          );
        }

        return PatientCard(
          padding: const EdgeInsets.symmetric(vertical: patientPadding),
          child: LayoutBuilder(
            builder: (context, constraints) => ScrollConfiguration(
              behavior: ScrollConfiguration.of(context).copyWith(
                dragDevices: PointerDeviceKind.values.toSet(),
                scrollbars: false,
              ),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                physics: const PageScrollPhysics(),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final (index, data) in list.indexed)
                      SizedBox(
                        width: constraints.maxWidth,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: patientPadding),
                          child: _Appointment(
                            key: ValueKey(
                                '${data['psychologistId']}-${_dateTime(data)}'),
                            data: data,
                            position: list.length > 1
                                ? '${index + 1} de ${list.length}'
                                : null,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Tarjeta de una sola fila para cuando no hay citas que mostrar.
class _CompactCard extends StatelessWidget {
  const _CompactCard({required this.text, this.onSchedule});

  final String text;
  final VoidCallback? onSchedule;

  @override
  Widget build(BuildContext context) {
    return PatientCard(
      child: Row(
        children: [
          const PatientIconBox(icon: 'agenda'),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Próxima cita', style: patientTitle()),
                Text(text, style: patientSubtitle()),
              ],
            ),
          ),
          if (onSchedule != null) ...[
            const SizedBox(width: 8),
            PatientButton(label: 'Agendar cita', onPressed: onSchedule!),
          ],
        ],
      ),
    );
  }
}

class _Title extends StatelessWidget {
  const _Title({this.trailing});

  final String? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const PatientIconBox(icon: 'agenda'),
        const SizedBox(width: 8),
        Expanded(
          child: Text('Próxima cita', style: patientTitle()),
        ),
        if (trailing != null) Text(trailing!, style: patientSubtitle(size: 12)),
      ],
    );
  }
}

class _Appointment extends StatefulWidget {
  const _Appointment({super.key, required this.data, this.position});

  final Map<String, dynamic> data;
  final String? position;

  @override
  State<_Appointment> createState() => _AppointmentState();
}

class _AppointmentState extends State<_Appointment> {
  static const _days = ['Lun', 'Mar', 'Mié', 'Jue', 'Vie', 'Sáb', 'Dom'];

  /// La especialidad y la foto están en el documento del psicólogo.
  late final Future<Map<String, dynamic>?> _psychologist = _loadPsychologist();

  Future<Map<String, dynamic>?> _loadPsychologist() async {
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
    final date = widget.data['date'] ?? '';
    final start = widget.data['startTime'] ?? '';
    final value = _NextAppointmentCardState._dateTime(widget.data);
    if (value == null) return '$date · $start';

    final hour = value.hour % 12 == 0 ? 12 : value.hour % 12;
    final minute = value.minute.toString().padLeft(2, '0');
    final period = value.hour < 12 ? 'a. m.' : 'p. m.';
    return '${_days[value.weekday - 1]} ${value.day} · '
        '$hour:$minute $period';
  }

  String? get _remaining {
    final value = _NextAppointmentCardState._dateTime(widget.data);
    if (value == null) return null;
    final now = DateTime.now();
    // En UTC para que un cambio de hora no altere la cuenta de días.
    final days = DateTime.utc(value.year, value.month, value.day)
        .difference(DateTime.utc(now.year, now.month, now.day))
        .inDays;
    if (days <= 0) return 'Hoy';
    return days == 1 ? 'Mañana' : 'En $days días';
  }

  @override
  Widget build(BuildContext context) {
    final name = widget.data['psychologistName'] as String? ?? 'Psicólogo';
    final remaining = _remaining;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Title(trailing: widget.position),
        const SizedBox(height: 10),
        Row(
          children: [
            FutureBuilder<Map<String, dynamic>?>(
              future: _psychologist,
              builder: (context, snapshot) => ProfileAvatar(
                name: name,
                photoUrl: snapshot.data?['photoUrl'] as String?,
                size: 54,
              ),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: patientTitle(size: 17)),
                  FutureBuilder<Map<String, dynamic>?>(
                    future: _psychologist,
                    builder: (context, snapshot) => Text(
                      snapshot.data?['specialty'] as String? ?? 'Psicólogo',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: patientSubtitle(),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            PatientButton(
              label: 'Ver detalle',
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => AppointmentDetailScreen(
                    appointmentData: widget.data,
                    isPast: false,
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            _Chip(text: _when, icon: 'agenda'),
            if (remaining != null) _Chip(text: remaining, highlighted: true),
          ],
        ),
      ],
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.text, this.icon, this.highlighted = false});

  final String text;
  final String? icon;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 36,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: highlighted ? CalmColors.tint : CalmColors.fill2,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            CalmIcon(icon!, size: 13, color: authGrey),
            const SizedBox(width: 5),
          ],
          Text(
            text,
            style: GoogleFonts.inter(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: highlighted ? authBlue : authDark,
            ),
          ),
        ],
      ),
    );
  }
}
