// Perfil público de un psicólogo, antes de agendar.
import 'package:flutter/material.dart';

import '../../models/psychologist_model.dart';
import '../../theme/calm_motion.dart';
import '../../theme/calm_theme.dart';
import '../../widgets/calm_icon.dart';
import '../../widgets/calm_ui.dart';
import '../../widgets/profile_avatar.dart';
import '../appointments/schedule_appointment_screen.dart';
import '../auth/widgets/auth_widgets.dart';
import '../patient/patient_card.dart';

class PsychologistDetailScreen extends StatelessWidget {
  final PsychologistModel psychologist;

  const PsychologistDetailScreen({super.key, required this.psychologist});

  @override
  Widget build(BuildContext context) {
    final side = calmSide(context);
    final price = psychologist.pricePerSession;
    final modality = psychologist.modalidad;

    return Scaffold(
      backgroundColor: CalmColors.background,
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(side, CalmSpace.sm, side, CalmSpace.md),
          child: AuthPrimaryButton(
            label: 'Agendar cita',
            showArrow: false,
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) =>
                    ScheduleAppointmentScreen(psychologist: psychologist),
              ),
            ),
          ),
        ),
      ),
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: EdgeInsets.fromLTRB(side, CalmSpace.md, side, CalmSpace.lg),
          children: Reveal.all([
            const Align(
              alignment: Alignment.centerLeft,
              child: CalmBackButton(),
            ),
            const SizedBox(height: CalmSpace.md),
            _hero(),
            const SizedBox(height: CalmSpace.md),
            _stats(),
            if (modality != null || price != null) ...[
              const SizedBox(height: CalmSpace.md),
              PatientCard(
                child: Column(
                  children: [
                    if (modality != null)
                      _InfoRow(
                        icon: 'video',
                        label: 'Modalidad',
                        value: modality,
                      ),
                    if (modality != null && price != null)
                      const Divider(height: 24),
                    if (price != null)
                      _InfoRow(
                        icon: 'grafica',
                        label: 'Precio por sesión',
                        value: '\$${price.toStringAsFixed(0)} COP',
                      ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: CalmSpace.md),
            const CalmStateCard(
              icon: 'agenda',
              title: 'Agenda abierta',
              text: 'Toca el botón inferior para ver horarios disponibles.',
            ),
          ]),
        ),
      ),
    );
  }

  Widget _hero() {
    final available = psychologist.isAvailable;

    return CalmHero(
      padding: const EdgeInsets.fromLTRB(18, 24, 18, 22),
      child: SizedBox(
        width: double.infinity,
        child: Column(
          children: [
            ProfileAvatar(
              name: psychologist.name,
              photoUrl: psychologist.photoUrl,
              size: 112,
            ),
            const SizedBox(height: CalmSpace.md),
            Text(
              psychologist.name,
              textAlign: TextAlign.center,
              style: CalmType.display
                  .copyWith(fontSize: 22, color: Colors.white),
            ),
            if (psychologist.specialty.isNotEmpty)
              Text(
                psychologist.specialty,
                textAlign: TextAlign.center,
                style: CalmType.body.copyWith(color: CalmColors.onHeroSoft),
              ),
            const SizedBox(height: CalmSpace.md),
            CalmPill(
              available ? 'Disponible' : 'No disponible',
              tone: available ? CalmTone.success : CalmTone.danger,
            ),
          ],
        ),
      ),
    );
  }

  Widget _stats() {
    final rating = psychologist.rating;
    final years = psychologist.yearsOfExperience;

    Widget figure(String value, String label) => Expanded(
          child: Column(
            children: [
              CountUp(value, style: CalmType.display.copyWith(fontSize: 22)),
              Text(label,
                  textAlign: TextAlign.center, style: CalmType.caption),
            ],
          ),
        );

    return PatientCard(
      child: IntrinsicHeight(
        child: Row(
          children: [
            // Sin calificación guardada se muestra un guion, no un cero.
            figure(
              rating > 0 ? '${rating.toStringAsFixed(1)} ★' : '–',
              'Calificación',
            ),
            const VerticalDivider(width: 1),
            figure(years > 0 ? '$years' : '–', 'Años de experiencia'),
            const VerticalDivider(width: 1),
            figure('${psychologist.reviewCount}', 'Reseñas'),
          ],
        ),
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

  /// Nombre de un icono de [CalmIcon].
  final String icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: CalmColors.tint,
            borderRadius: BorderRadius.circular(CalmRadius.iconBox),
          ),
          child: CalmIcon(icon, size: 22),
        ),
        const SizedBox(width: CalmSpace.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: CalmType.caption),
              Text(value, style: CalmType.label.copyWith(fontSize: 15)),
            ],
          ),
        ),
      ],
    );
  }
}
