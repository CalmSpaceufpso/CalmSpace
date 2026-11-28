import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../theme/calm_motion.dart';
import '../theme/calm_theme.dart';

/// Control segmentado de la guía: 44 de alto y la opción activa con degradado,
/// que se desliza hasta la elegida.
class CalmSegmented extends StatelessWidget {
  const CalmSegmented({
    super.key,
    required this.options,
    required this.selected,
    required this.onChanged,
  });

  final List<String> options;

  /// Fuera de rango no se marca ninguna.
  final int selected;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final marked = selected >= 0 && selected < options.length;
    final duration =
        CalmMotion.reduced(context) ? Duration.zero : CalmMotion.slide;

    return Container(
      height: 44,
      decoration: BoxDecoration(
        color: const Color(0xFFE8EEF9),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Stack(
        children: [
          if (marked)
            Positioned.fill(
              child: AnimatedAlign(
                duration: duration,
                curve: CalmMotion.ease,
                alignment: Alignment(
                  options.length < 2
                      ? 0
                      : -1 + 2 * selected / (options.length - 1),
                  0,
                ),
                child: FractionallySizedBox(
                  widthFactor: 1 / options.length,
                  heightFactor: 1,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: calmPrimaryGradient,
                      borderRadius: BorderRadius.circular(22),
                      boxShadow: CalmShadows.button,
                    ),
                  ),
                ),
              ),
            ),
          Row(
            children: [
              for (final (index, option) in options.indexed)
                Expanded(
                  child: Semantics(
                    button: true,
                    selected: index == selected,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => onChanged(index),
                      child: SizedBox(
                        height: 44,
                        child: Center(
                          child: AnimatedDefaultTextStyle(
                            duration: duration,
                            style: GoogleFonts.inter(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: index == selected
                                  ? Colors.white
                                  : CalmColors.text,
                            ),
                            child: Text(option),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
