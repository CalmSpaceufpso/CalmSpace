import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../theme/calm_theme.dart';

/// Icono propio de CalmSpace (assets/images/icons, 24 x 24 y azul).
///
/// ```dart
/// CalmIcon('agenda')                      // azul
/// CalmIcon('agenda', active: false)       // gris azulado
/// CalmIcon('agenda', duotono: true)       // con sus dos tonos, sin teñir
/// ```
class CalmIcon extends StatelessWidget {
  const CalmIcon(
    this.name, {
    super.key,
    this.size = 24,
    this.active = true,
    this.duotono = false,
    this.color,
    this.semanticLabel,
  });

  static const Color activeColor = CalmColors.primary;
  static const Color inactiveColor = CalmColors.iconInactive;

  /// Iconos que tienen archivo `_duotono`. Los demás se muestran normales.
  static const Set<String> duotoneIcons = {
    'agenda', 'campana', 'candado', 'corazon_pulso', 'correo', 'editar', //
    'enviar', 'escudo', 'estrella', 'filtro', 'hoja', 'inicio', 'luna',
    'mensajes', 'ojo',
  };

  /// Nombre del archivo sin extensión.
  final String name;
  final double size;
  final bool active;
  final bool duotono;

  /// Para fondos donde no sirven el azul ni el gris (por ejemplo, blanco).
  /// No se aplica a los duotono.
  final Color? color;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final useDuotone = duotono && duotoneIcons.contains(name);
    final tint = color ?? (active ? activeColor : inactiveColor);

    // Center evita que el dibujo se estire dentro de un contenedor fijo.
    return Center(
      widthFactor: 1,
      heightFactor: 1,
      child: SvgPicture.asset(
        'assets/images/icons/$name${useDuotone ? '_duotono' : ''}.svg',
        width: size,
        height: size,
        colorFilter:
            useDuotone ? null : ColorFilter.mode(tint, BlendMode.srcIn),
        semanticsLabel: semanticLabel,
      ),
    );
  }
}
