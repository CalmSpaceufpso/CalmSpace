import 'package:flutter/material.dart';

import '../../../widgets/calm_ui.dart';

/// Buscador de la guía: blanco, radio 28 y sombra suave.
class SearchBarWidget extends StatelessWidget {
  final Function(String) onChanged;

  const SearchBarWidget({super.key, required this.onChanged});

  @override
  Widget build(BuildContext context) => CalmSearchField(
        hint: 'Buscar por nombre o especialidad',
        onChanged: onChanged,
      );
}
