// Barra inferior de paciente y psicólogo (guía de diseño).
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../theme/calm_motion.dart';
import '../theme/calm_theme.dart';
import 'calm_badge.dart';
import 'calm_icon.dart';

/// Icono de [CalmIcon] y texto de una pestaña.
typedef CalmNavItem = (String, String);

class CalmNavBar extends StatelessWidget {
  const CalmNavBar({
    super.key,
    required this.items,
    required this.current,
    required this.onTap,
    this.unread = 0,
    this.badgeIcon = 'mensajes',
  });

  static const List<CalmNavItem> patient = [
    ('inicio', 'Inicio'),
    ('buscar', 'Buscar'),
    ('agenda', 'Agenda'),
    ('mensajes', 'Mensajes'),
    ('perfil', 'Perfil'),
  ];

  static const List<CalmNavItem> psychologist = [
    ('inicio', 'Inicio'),
    ('reloj', 'Horarios'),
    ('agenda', 'Citas'),
    ('mensajes', 'Mensajes'),
    ('perfil', 'Perfil'),
  ];

  static const List<CalmNavItem> admin = [
    ('grafica', 'Panel'),
    ('usuario_check', 'Usuarios'),
    ('escudo', 'Psicólogos'),
    ('perfil', 'Perfil'),
  ];

  /// Icono que lleva la bolita con [unread].
  final String badgeIcon;

  /// En el orden de las pestañas.
  final List<CalmNavItem> items;
  final int current;
  final ValueChanged<int> onTap;

  /// Conversaciones con mensajes sin leer.
  final int unread;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: CalmColors.background,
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
                child: Stack(
                  children: [
                    _pill(context),
                    Row(
                      children: [
                        for (final (index, item) in items.indexed)
                          Expanded(child: _item(context, index, item)),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Píldora de 64 x 36 que se desliza hasta el icono de la pestaña activa.
  Widget _pill(BuildContext context) {
    return Positioned(
      // Los iconos y textos miden 54 y van centrados en los 84 de la barra.
      top: 15,
      left: 0,
      right: 0,
      height: 36,
      child: AnimatedAlign(
        duration: CalmMotion.reduced(context)
            ? Duration.zero
            : const Duration(milliseconds: 420),
        curve: CalmMotion.spring,
        alignment: Alignment(-1 + 2 * current / (items.length - 1), 0),
        child: FractionallySizedBox(
          widthFactor: 1 / items.length,
          child: Center(
            child: Container(
              width: 64,
              height: 36,
              decoration: BoxDecoration(
                color: CalmColors.tint,
                borderRadius: BorderRadius.circular(18),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _item(BuildContext context, int index, CalmNavItem item) {
    final (icon, label) = item;
    final selected = current == index;
    final color = selected ? CalmColors.primary : CalmColors.textFaint;

    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        onTap: () {
          if (!selected) HapticFeedback.selectionClick();
          onTap(index);
        },
        borderRadius: BorderRadius.circular(20),
        splashColor: Colors.transparent,
        highlightColor: Colors.transparent,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              height: 36,
              // Los iconos sin duotono salen en azul al seleccionarse.
              child: Center(
                child: AnimatedScale(
                  scale: selected ? 1.12 : 1,
                  duration: CalmMotion.slide,
                  curve: CalmMotion.spring,
                  child: CalmBadge(
                    count: icon == badgeIcon ? unread : 0,
                    child: CalmIcon(icon,
                        size: 24, active: selected, duotono: selected),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 4),
            SizedBox(
              height: 14,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: AnimatedDefaultTextStyle(
                  duration: CalmMotion.quick,
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                    color: color,
                    height: 1.2,
                  ),
                  child: Text(label, textScaler: TextScaler.noScaling),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
