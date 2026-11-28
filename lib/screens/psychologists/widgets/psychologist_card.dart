// lib/screens/psychologists/widgets/psychologist_card.dart

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../models/psychologist_model.dart';
import '../../../theme/calm_theme.dart';
import '../../../widgets/calm_icon.dart';
import '../../../widgets/profile_avatar.dart';
import '../../patient/patient_card.dart';

class PsychologistCard extends StatelessWidget {
  final PsychologistModel psychologist;
  final VoidCallback onTap;

  const PsychologistCard({
    super.key,
    required this.psychologist,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final button = PatientButton(
      label: 'Ver perfil',
      onPressed: onTap,
      compact: true,
    );

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: PatientCard(
        padding: const EdgeInsets.fromLTRB(10, 13, 10, 13),
        child: LayoutBuilder(
          builder: (context, constraints) {
            // En pantallas muy estrechas el botón baja para no cortar nombres.
            final wide = constraints.maxWidth >= 290;
            final roomy = constraints.maxWidth >= 320;

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 90),
                  child: Row(
                    children: [
                      ProfileAvatar(
                        name: psychologist.name,
                        photoUrl: psychologist.photoUrl,
                        size: roomy ? 88 : 72,
                      ),
                      const SizedBox(width: 13),
                      Expanded(child: _details()),
                      if (wide) ...[const SizedBox(width: 6), button],
                    ],
                  ),
                ),
                if (!wide) ...[
                  const SizedBox(height: 8),
                  Align(alignment: Alignment.centerRight, child: button),
                ],
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _details() {
    final rating = psychologist.rating;
    final reviews = psychologist.reviewCount;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(psychologist.name,
            style: patientTitle(size: 16, weight: FontWeight.w700)),
        const SizedBox(height: 2),
        if (psychologist.specialty.isNotEmpty)
          Text(psychologist.specialty, style: patientSubtitle(size: 13)),
        // Solo si hay una calificación guardada.
        if (rating > 0) ...[
          const SizedBox(height: 3),
          Row(
            children: [
              const CalmIcon('estrella', size: 15, color: CalmColors.star),
              const SizedBox(width: 4),
              Text(rating.toStringAsFixed(1), style: patientTitle(size: 13)),
              if (reviews > 0)
                Flexible(
                  child: Text(
                    ' · $reviews ${reviews == 1 ? 'reseña' : 'reseñas'}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: patientSubtitle(size: 13)
                        .copyWith(color: CalmColors.textFaint),
                  ),
                ),
            ],
          ),
        ],
        if (psychologist.topics.isNotEmpty) ...[
          const SizedBox(height: 6),
          Wrap(
            spacing: 5,
            runSpacing: 5,
            children: [
              for (final area in psychologist.topics)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: CalmColors.tint,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    area,
                    style: GoogleFonts.inter(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: CalmColors.textSecondary,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }
}
