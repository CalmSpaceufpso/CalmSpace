import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Trazo bajo un texto (assets/images/icons/Subrayado.svg, 142 x 5, azul con
/// las puntas difuminadas).
class CalmUnderline extends StatelessWidget {
  const CalmUnderline({super.key, this.width = 142, this.color});

  final double width;

  /// Para fondos donde el azul no se ve; conserva el difuminado.
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final tint = color;

    return SvgPicture.asset(
      'assets/images/icons/Subrayado.svg',
      width: width,
      height: 5,
      fit: BoxFit.fill,
      colorFilter:
          tint == null ? null : ColorFilter.mode(tint, BlendMode.srcIn),
    );
  }
}
