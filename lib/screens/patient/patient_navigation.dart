// Barra inferior del paciente y pestaña de mensajes.
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'patient_card.dart';
import '../../widgets/calm_icon.dart';
import '../../theme/calm_theme.dart';

class PatientNavBar extends StatelessWidget {
  const PatientNavBar({super.key, required this.current, required this.onTap});

  final int current;
  final ValueChanged<int> onTap;

  /// Icono y texto, en el orden de las pestañas.
  static const List<(String, String)> _items = [
    ('inicio', 'Inicio'),
    ('buscar', 'Buscar'),
    ('agenda', 'Agenda'),
    ('mensajes', 'Mensajes'),
    ('perfil', 'Perfil'),
  ];

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: patientBackground,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.only(top: 4, bottom: 6),
          // El alto lo marca el contenido; no debe ocupar toda la pantalla.
          child: Center(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 390),
              child: Container(
                height: 84,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(CalmRadius.sheet),
                  boxShadow: CalmShadows.card,
                ),
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Row(
                  children: [
                    for (final (index, item) in _items.indexed)
                      Expanded(child: _item(index, item)),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _item(int index, (String, String) item) {
    final (icon, label) = item;
    final selected = current == index;
    final color = selected ? CalmColors.primary : CalmColors.iconInactive;

    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        onTap: () => onTap(index),
        borderRadius: BorderRadius.circular(20),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Píldora de 64 x 36 solo detrás del icono.
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 64,
              height: 36,
              decoration: BoxDecoration(
                color: selected ? CalmColors.tint : Colors.transparent,
                borderRadius: BorderRadius.circular(18),
              ),
              // Buscar y Perfil no tienen duotono: salen en azul.
              child: CalmIcon(icon,
                  size: 24, active: selected, duotono: selected),
            ),
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                textScaler: TextScaler.noScaling,
                style: GoogleFonts.inter(
                  fontSize: 11,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  color: color,
                  height: 1.2,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// La mensajería todavía no existe en esta rama.
class PatientMessagesTab extends StatelessWidget {
  const PatientMessagesTab({super.key});

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: patientBackground,
      child: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const CalmIcon('mensajes', size: 56, active: false),
                const SizedBox(height: 16),
                Text('Mensajes', style: patientTitle(size: 20)),
                const SizedBox(height: 6),
                Text('La mensajería aún no está disponible.',
                    textAlign: TextAlign.center,
                    style: patientSubtitle(size: 14)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
