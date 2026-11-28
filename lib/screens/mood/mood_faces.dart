import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Carita (SVG en assets/images/animo) con sus colores: el de fondo y el del
/// trazo, según DESIGN.md.
typedef MoodFace = ({String asset, Color background, Color accent});

/// En el mismo orden que los estados de `MoodData`.
const List<MoodFace> moodFaces = [
  (asset: 'muy_mal', background: Color(0xFFF6DDD6), accent: Color(0xFFB85C4A)),
  (asset: 'mal', background: Color(0xFFF8E6D2), accent: Color(0xFFC98443)),
  (asset: 'regular', background: Color(0xFFECE9F6), accent: Color(0xFF7B72B8)),
  (asset: 'bien', background: Color(0xFFDDF0F0), accent: Color(0xFF2E9A9B)),
  (asset: 'excelente', background: Color(0xFFDCE8FF), accent: Color(0xFF1F5FE0)),
];

enum MoodFaceStyle {
  /// Como viene en el SVG: círculo de color claro y trazo oscuro.
  original,

  /// Círculo blanco y trazo de color.
  onWhite,

  /// Círculo del color oscuro y trazo blanco.
  filled,
}

/// Carita de un estado. Los colores se cambian sin modificar el SVG.
class MoodFaceIcon extends StatelessWidget {
  const MoodFaceIcon(
    this.index, {
    super.key,
    required this.size,
    this.style = MoodFaceStyle.original,
  });

  final int index;
  final double size;
  final MoodFaceStyle style;

  @override
  Widget build(BuildContext context) {
    final face = moodFaces[index];
    final mapper = switch (style) {
      MoodFaceStyle.original => null,
      MoodFaceStyle.onWhite => _Swap({face.background: Colors.white}),
      MoodFaceStyle.filled => _Swap({
          face.background: face.accent,
          face.accent: Colors.white,
        }),
    };

    return SvgPicture(
      SvgAssetLoader(
        'assets/images/animo/${face.asset}.svg',
        colorMapper: mapper,
      ),
      width: size,
      height: size,
    );
  }
}

/// Reemplaza unos colores del SVG por otros.
@immutable
class _Swap extends ColorMapper {
  const _Swap(this.colors);

  final Map<Color, Color> colors;

  @override
  Color substitute(
    String? id,
    String elementName,
    String attributeName,
    Color color,
  ) =>
      colors[color] ?? color;

  // La igualdad permite reutilizar el dibujo ya cargado.
  @override
  bool operator ==(Object other) =>
      other is _Swap &&
      other.colors.length == colors.length &&
      colors.entries.every((e) => other.colors[e.key] == e.value);

  @override
  int get hashCode => Object.hashAllUnordered(
      colors.entries.map((e) => Object.hash(e.key, e.value)));
}
