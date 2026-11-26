import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../theme/calm_theme.dart';

/// Chip de selección: píldora de 40 px; seleccionado con degradado.
class CalmFilterChip extends StatelessWidget {
  const CalmFilterChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          height: 40,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: selected ? null : CalmColors.fill2,
            gradient: selected ? calmPrimaryGradient : null,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: selected ? Colors.transparent : CalmColors.border,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(
                  icon,
                  size: 19,
                  color: selected ? Colors.white : CalmColors.textSecondary,
                ),
                const SizedBox(width: 8),
              ],
              Text(
                label,
                style: GoogleFonts.inter(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: selected ? Colors.white : CalmColors.text,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
