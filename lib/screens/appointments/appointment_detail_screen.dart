import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../theme/calm_theme.dart';
import '../../utils/open_meeting.dart';
import '../../utils/spanish_dates.dart';
import '../../widgets/calm_icon.dart';
import '../../widgets/profile_avatar.dart';
import '../auth/widgets/auth_widgets.dart';
import '../patient/patient_card.dart';
import '../../widgets/calm_ui.dart';

class AppointmentDetailScreen extends StatelessWidget {
  final Map<String, dynamic> appointmentData;
  final bool isPast;

  const AppointmentDetailScreen({
    super.key,
    required this.appointmentData,
    required this.isPast,
    this.viewerIsPsychologist = false,
  });

  /// El psicólogo ve los datos del paciente.
  final bool viewerIsPsychologist;

  bool get _isCancelled => const ['cancelled', 'canceled', 'cancelada']
      .contains('${appointmentData['status']}'.trim().toLowerCase());

  /// "Sábado 29 de noviembre de 2026".
  String get _date {
    final start = appointmentTime(appointmentData);
    if (start == null) return '${appointmentData['date'] ?? ''}';
    return '${longWeekdays[start.weekday - 1]} ${start.day} de '
        '${monthNames[start.month - 1].toLowerCase()} de ${start.year}';
  }

  /// "10:00 – 10:50 a. m.".
  String get _hours {
    final start = appointmentTime(appointmentData);
    final end = appointmentTime(appointmentData, 'endTime');
    if (start == null) {
      return '${appointmentData['startTime'] ?? ''} - '
          '${appointmentData['endTime'] ?? ''}';
    }
    return end == null ? time12(start) : timeRange12(start, end);
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final side = width > 594 ? (width - 560) / 2 : patientMargin;

    return Scaffold(
      backgroundColor: patientBackground,
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: EdgeInsets.fromLTRB(side, patientGap, side, 24),
          children: [
            const _Header(),
            const SizedBox(height: 18),
            _PersonCard(
              data: appointmentData,
              isPast: isPast,
              isCancelled: _isCancelled,
              showPatient: viewerIsPsychologist,
            ),
            const SizedBox(height: patientGap),
            PatientCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('Información de la sesión',
                      style: patientTitle(size: 16)),
                  const SizedBox(height: 12),
                  _InfoRow(icon: 'agenda', label: 'Fecha', value: _date),
                  const _Line(),
                  _InfoRow(icon: 'reloj', label: 'Horario', value: _hours),
                  const _Line(),
                  const _InfoRow(
                    icon: 'video',
                    label: 'Modalidad',
                    value: 'Videollamada online',
                  ),
                ],
              ),
            ),
            const SizedBox(height: patientGap),
            _Instructions(
              isPast: isPast,
              isCancelled: _isCancelled,
              forPsychologist: viewerIsPsychologist,
              cancelReason: '${appointmentData['cancelReason'] ?? ''}'.trim(),
            ),
          ],
        ),
      ),
      // El botón queda siempre a la vista, bajo el contenido.
      bottomNavigationBar: isPast
          ? null
          : SafeArea(
              top: false,
              child: Padding(
                padding: EdgeInsets.fromLTRB(side, 8, side, 14),
                child: AuthPrimaryButton(
                  label: 'Unirse a la sesión',
                  showArrow: false,
                  onPressed: () => openMeeting(
                    context,
                    appointmentData['meetingUrl'] as String?,
                  ),
                ),
              ),
            ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const CalmBackButton(),
        Expanded(
          child: Text(
            'Detalles de la cita',
            textAlign: TextAlign.center,
            style: patientTitle(size: 17),
          ),
        ),
        // Equilibra el botón para que el título quede centrado.
        const SizedBox(width: 48),
      ],
    );
  }
}

/// Tarjeta azul con el estado y los datos de la otra persona.
class _PersonCard extends StatefulWidget {
  const _PersonCard({
    required this.data,
    required this.isPast,
    required this.isCancelled,
    required this.showPatient,
  });

  final Map<String, dynamic> data;
  final bool isPast;
  final bool isCancelled;
  final bool showPatient;

  @override
  State<_PersonCard> createState() => _PersonCardState();
}

class _PersonCardState extends State<_PersonCard> {
  /// Foto y especialidad están en el documento de la persona.
  late final Future<Map<String, dynamic>?> _profile = _load();

  Future<Map<String, dynamic>?> _load() async {
    final id = widget.data[widget.showPatient ? 'patientId' : 'psychologistId']
        as String?;
    if (id == null || id.isEmpty) return null;
    try {
      final doc =
          await FirebaseFirestore.instance.collection('users').doc(id).get();
      return doc.data();
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final name = widget.showPatient
        ? widget.data['patientName'] as String? ?? 'Paciente'
        : widget.data['psychologistName'] as String? ?? 'Psicólogo';
    const soft = CalmColors.onHeroSoft;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(CalmRadius.card),
        gradient: calmCardGradient,
        boxShadow: CalmShadows.button,
      ),
      child: FutureBuilder<Map<String, dynamic>?>(
        future: _profile,
        builder: (context, snapshot) {
          final specialty = widget.showPatient
              ? 'Paciente'
              : snapshot.data?['specialty'] as String? ?? '';
          return Column(
            children: [
              ProfileAvatar(
                name: name,
                photoUrl: snapshot.data?['photoUrl'] as String?,
                size: 88,
              ),
              const SizedBox(height: 12),
              Text(
                name,
                textAlign: TextAlign.center,
                style: patientTitle(size: 19, weight: FontWeight.w700)
                    .copyWith(
                      color: Colors.white,
                    ),
              ),
              if (specialty.isNotEmpty)
                Text(
                  specialty,
                  textAlign: TextAlign.center,
                  style: patientSubtitle(size: 13).copyWith(color: soft),
                ),
              const SizedBox(height: 12),
              _StatusPill(
                isPast: widget.isPast,
                isCancelled: widget.isCancelled,
              ),
            ],
          );
        },
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.isPast, required this.isCancelled});

  final bool isPast;
  final bool isCancelled;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: isCancelled
                  ? CalmColors.coral
                  : isPast
                      ? CalmColors.textFaint
                      : CalmColors.aqua,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 7),
          Text(
            isCancelled
                ? 'Cita cancelada'
                : isPast
                    ? 'Cita finalizada'
                    : 'Cita confirmada',
            style: GoogleFonts.inter(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: isCancelled
                  ? CalmColors.errorText
                  : isPast
                      ? CalmColors.textSecondary
                      : CalmColors.successText,
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final String icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        PatientIconBox(icon: icon),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label,
                  style: patientSubtitle(size: 13)
                      .copyWith(color: CalmColors.textFaint)),
              Text(value, style: patientTitle(size: 15)),
            ],
          ),
        ),
      ],
    );
  }
}

class _Line extends StatelessWidget {
  const _Line();

  @override
  Widget build(BuildContext context) => const Padding(
        padding: EdgeInsets.symmetric(vertical: 10),
        child: Divider(height: 1, color: CalmColors.border),
      );
}

class _Instructions extends StatelessWidget {
  const _Instructions({
    required this.isPast,
    required this.isCancelled,
    required this.forPsychologist,
    required this.cancelReason,
  });

  final String cancelReason;

  final bool isPast;
  final bool isCancelled;
  final bool forPsychologist;

  String get _text {
    if (isCancelled) {
      return cancelReason.isEmpty
          ? 'Esta sesión fue cancelada.'
          : 'Esta sesión fue cancelada. Motivo: $cancelReason';
    }
    if (!isPast) {
      return 'Por favor, conéctate 5 minutos antes de la hora acordada. '
          'Asegúrate de estar en un lugar tranquilo y con buena conexión a '
          'internet.';
    }
    return forPsychologist
        ? 'Esta sesión ya concluyó.'
        : 'Esta sesión ya concluyó. Puedes reservar una nueva sesión desde '
            'el catálogo.';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(patientPadding),
      decoration: BoxDecoration(
        color: CalmColors.tint,
        borderRadius: BorderRadius.circular(CalmRadius.card),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const CalmIcon('ayuda', size: 24),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Instrucciones', style: patientTitle(size: 15)),
                const SizedBox(height: 4),
                Text(
                  _text,
                  style: patientSubtitle(size: 13),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
