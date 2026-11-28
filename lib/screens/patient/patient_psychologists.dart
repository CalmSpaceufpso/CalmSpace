// Psicólogos disponibles en el inicio del paciente.
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../models/psychologist_model.dart';
import '../auth/widgets/auth_widgets.dart';
import '../psychologists/psychologist_detail_screen.dart';
import 'patient_card.dart';
import '../../widgets/calm_icon.dart';
import '../../theme/calm_theme.dart';
import '../../widgets/calm_ui.dart';
import '../../widgets/profile_avatar.dart';

class AvailablePsychologists extends StatefulWidget {
  const AvailablePsychologists({super.key, required this.onViewAll});

  final VoidCallback onViewAll;

  @override
  State<AvailablePsychologists> createState() => _AvailablePsychologistsState();
}

class _AvailablePsychologistsState extends State<AvailablePsychologists> {
  late final Stream<QuerySnapshot<Map<String, dynamic>>> _psychologists =
      FirebaseFirestore.instance
          .collection('users')
          .where('role', isEqualTo: 'Psicólogo')
          .where('status', isEqualTo: 'activo')
          .limit(4)
          .snapshots();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text('Psicólogos disponibles',
                  style: patientTitle()),
            ),
            TextButton(
              onPressed: widget.onViewAll,
              style: TextButton.styleFrom(foregroundColor: authBlue),
              child: Text('Ver todos',
                  style: GoogleFonts.inter(
                      fontSize: 13, fontWeight: FontWeight.w700)),
            ),
          ],
        ),
        const SizedBox(height: patientGap / 2),
        StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: _psychologists,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return CalmSkeletonList(rows: 2);
            }
            final docs = snapshot.data?.docs ?? [];
            if (docs.isEmpty) {
              return PatientCard(
                child: Column(
                  children: [
                    const Icon(Icons.people_outline_rounded,
                        size: 36, color: patientMuted),
                    const SizedBox(height: 8),
                    Text('Aún no hay psicólogos disponibles',
                        textAlign: TextAlign.center, style: patientSubtitle()),
                  ],
                ),
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (index, doc) in docs.indexed) ...[
                  if (index > 0) const SizedBox(height: patientGap),
                  _PsychologistCard(id: doc.id, data: doc.data()),
                ],
              ],
            );
          },
        ),
      ],
    );
  }
}

class _PsychologistCard extends StatelessWidget {
  const _PsychologistCard({required this.id, required this.data});

  final String id;
  final Map<String, dynamic> data;

  @override
  Widget build(BuildContext context) {
    final name = (data['name'] ?? data['fullName'] ?? 'Sin nombre') as String;
    final specialty = (data['specialty'] as String?)?.trim() ?? '';
    final rating = (data['rating'] as num?)?.toDouble();

    return PatientCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              ProfileAvatar(
                name: name,
                photoUrl: data['photoUrl'] as String?,
                size: 56,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Sin límite de líneas: el nombre nunca se corta.
                    Text(name, style: patientTitle(size: 17)),
                    if (specialty.isNotEmpty)
                      Text(specialty, style: patientSubtitle(size: 13)),
                    if (rating != null && rating > 0) ...[
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          const CalmIcon('estrella',
                              color: CalmColors.star, size: 15),
                          const SizedBox(width: 3),
                          Text(rating.toStringAsFixed(1),
                              style: patientTitle(size: 12)),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerRight,
            child: PatientButton(
              label: 'Ver perfil',
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => PsychologistDetailScreen(
                    psychologist: PsychologistModel.fromFirestore(data, id),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
