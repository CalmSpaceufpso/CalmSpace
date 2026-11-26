// Colores, sombras y radios de CalmSpace, según la guía de diseño (DESIGN.md).
import 'dart:math' as math;

import 'package:flutter/material.dart';

abstract final class CalmColors {
  static const primary = Color(0xFF1F5FE0);
  static const primaryTop = Color(0xFF2F6FEF);
  static const primaryPressedTop = Color(0xFF2A63DB);
  static const primaryPressedBottom = Color(0xFF1A4FC0);
  static const primaryDisabled = Color(0xFFC9D6EE);

  static const background = Color(0xFFF7F9FD);
  static const text = Color(0xFF0B1F3A);
  static const textSecondary = Color(0xFF5B6B82);
  static const textFaint = Color(0xFF8A97AB);
  static const iconInactive = Color(0xFF7C8AA0);

  static const tint = Color(0xFFE8F0FF);
  static const tintPressed = Color(0xFFD5E3FB);
  static const fill = Color(0xFFF4F7FC);
  static const fill2 = Color(0xFFF1F4FA);
  static const border = Color(0xFFE3E9F3);
  static const disabledText = Color(0xFFA9B6CC);
  static const emptyBar = Color(0xFFE6EAF2);

  static const aqua = Color(0xFF35C2C1);
  static const successText = Color(0xFF14806A);
  static const coral = Color(0xFFE0604E);
  static const star = Color(0xFFF5B82E);
}

abstract final class CalmRadius {
  static const double field = 16;
  static const double button = 28;
  static const double card = 24;
  static const double sheet = 32;
  static const double moodTile = 20;
  static const double iconBox = 12;
}

abstract final class CalmShadows {
  /// La guía da el desenfoque como sigma; Flutter pide el radio equivalente.
  static BoxShadow _shadow(Color color, double y, double sigma) => BoxShadow(
        color: color,
        offset: Offset(0, y),
        blurRadius: (sigma - 0.5) * math.sqrt(3),
      );

  static final card = [_shadow(const Color(0x141E468C), 8, 11)];
  static final button = [_shadow(const Color(0x471F5FE0), 5, 5)];
  static final soft = [_shadow(const Color(0x1A1E468C), 4, 6)];
  static final mood = [_shadow(const Color(0x6135C2C1), 8, 7)];
}

/// Degradado vertical de los botones y chips seleccionados.
const LinearGradient calmPrimaryGradient = LinearGradient(
  begin: Alignment.topCenter,
  end: Alignment.bottomCenter,
  colors: [CalmColors.primaryTop, CalmColors.primary],
);

/// Tema general. Los componentes propios aplican el resto de la guía.
ThemeData calmTheme() => ThemeData(
      useMaterial3: true,
      primaryColor: CalmColors.primary,
      colorScheme: ColorScheme.fromSeed(
        seedColor: CalmColors.primary,
        primary: CalmColors.primary,
      ),
      scaffoldBackgroundColor: CalmColors.background,
    );
