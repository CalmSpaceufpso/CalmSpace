// lib/screens/psychologists/widgets/empty_state_widget.dart

import 'package:flutter/material.dart';

import '../../patient/patient_card.dart';

class EmptyStateWidget extends StatelessWidget {
  final String searchQuery;
  final bool hasFilters;
  final VoidCallback onClearFilters;

  /// Tema elegido, para nombrarlo en el mensaje.
  final String? topic;

  const EmptyStateWidget({
    super.key,
    required this.searchQuery,
    required this.hasFilters,
    required this.onClearFilters,
    this.topic,
  });

  @override
  Widget build(BuildContext context) {
    final String title;
    final String message;
    if (searchQuery.isNotEmpty) {
      title = 'Sin resultados para "$searchQuery"';
      message = 'Prueba con otro nombre o especialidad.';
    } else if (topic != null) {
      title = 'Nadie atiende "$topic" por ahora';
      message = 'Prueba con otro tema o mira todos los psicólogos.';
    } else if (hasFilters) {
      title = 'Ningún psicólogo coincide';
      message = 'Cambia o quita los filtros.';
    } else {
      title = 'Aún no hay psicólogos disponibles';
      message = 'Vuelve a mirar más tarde.';
    }

    return Align(
      alignment: Alignment.topCenter,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
            patientMargin, 8, patientMargin, 32),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: SizedBox(
            width: double.infinity,
            child: PatientCard(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const PatientIconBox(icon: 'buscar', size: 56),
                  const SizedBox(height: 14),
                  Text(title,
                      textAlign: TextAlign.center,
                      style: patientTitle(size: 17)),
                  const SizedBox(height: 6),
                  Text(message,
                      textAlign: TextAlign.center,
                      style: patientSubtitle(size: 13)),
                  if (hasFilters) ...[
                    const SizedBox(height: 16),
                    PatientButton(
                      label: 'Ver todos',
                      onPressed: onClearFilters,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
