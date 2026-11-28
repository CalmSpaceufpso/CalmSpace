// Colores, sombras y radios de CalmSpace, según la guía de diseño (DESIGN.md).
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'calm_motion.dart';

abstract final class CalmColors {
  static const primary = Color(0xFF1F5FE0);
  static const primaryTop = Color(0xFF2F6FEF);
  static const primaryPressedTop = Color(0xFF2A63DB);
  static const primaryPressedBottom = Color(0xFF1A4FC0);
  static const primaryDisabled = Color(0xFFC9D6EE);

  static const background = Color(0xFFF7F9FD);
  static const text = Color(0xFF0B1F3A);
  static const textSecondary = Color(0xFF5B6B82);
  /// Texto tenue. Es el gris más claro que cumple 4.5:1 sobre el fondo.
  static const textFaint = Color(0xFF647289);
  /// Solo iconos: como texto no tiene contraste suficiente.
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

  /// Mensajes de error escritos; `coral` queda para iconos y bordes.
  static const errorText = Color(0xFFB9472E);

  /// Texto secundario sobre los bloques azules.
  static const onHeroSoft = Color(0xFFD9E6FF);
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

/// Escala de espaciado (múltiplos de 4, con el margen de pantalla de la guía).
abstract final class CalmSpace {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 14;
  static const double page = 17;
  static const double lg = 20;
  static const double xl = 28;
  static const double xxl = 40;
}

/// Fuente de títulos y cifras: Plus Jakarta Sans. Solo pesos 600 y 700.
TextStyle calmHeadingFont({
  required double size,
  FontWeight weight = FontWeight.w700,
  Color color = CalmColors.text,
  double height = 1.25,
}) =>
    GoogleFonts.plusJakartaSans(
      fontSize: size,
      fontWeight: weight,
      color: color,
      height: height,
      // En tamaños grandes las letras se juntan un poco.
      letterSpacing: size >= 20 ? -size * 0.015 : 0,
    );

/// Fuente de texto, etiquetas y controles: Inter (400, 500, 600 y 700).
TextStyle calmBodyFont({
  required double size,
  FontWeight weight = FontWeight.w400,
  Color color = CalmColors.textSecondary,
  double height = 1.35,
}) =>
    GoogleFonts.inter(
      fontSize: size,
      fontWeight: weight,
      color: color,
      height: height,
    );

/// Carga de antemano los pesos que usa la app, para que la letra no cambie
/// a la vista. Los archivos van en `assets/google_fonts/`; un peso nuevo
/// necesita su archivo allí.
Future<void> calmPreloadFonts() async {
  try {
    await GoogleFonts.pendingFonts([
      for (final weight in const [
        FontWeight.w400,
        FontWeight.w500,
        FontWeight.w600,
        FontWeight.w700,
      ])
        GoogleFonts.inter(fontWeight: weight),
      for (final weight in const [FontWeight.w600, FontWeight.w700])
        GoogleFonts.plusJakartaSans(fontWeight: weight),
    ]);
  } catch (e) {
    debugPrint('No se pudieron cargar las fuentes: $e');
  }
}

/// Escala tipográfica: 11, 12, 13, 14, 15, 16, 17, 19, 22, 24, 28 y 32.
abstract final class CalmType {
  /// Título de pantalla: 28/700.
  static TextStyle get display => calmHeadingFont(size: 28, height: 1.2);

  /// Título de tarjeta: 19/600.
  static TextStyle get title =>
      calmHeadingFont(size: 19, weight: FontWeight.w600, height: 1.3);

  /// Encabezado de bloque: 16/600.
  static TextStyle get heading => title.copyWith(fontSize: 16);

  /// Título de fila o dato destacado: 15/600.
  static TextStyle get label => calmBodyFont(
        size: 15,
        weight: FontWeight.w600,
        color: CalmColors.text,
        height: 1.3,
      );

  /// Texto de apoyo: 14/400.
  static TextStyle get body => calmBodyFont(size: 14);

  /// Dato secundario: 12/400.
  static TextStyle get caption =>
      body.copyWith(fontSize: 12, color: CalmColors.textFaint);

  /// Antetítulo en gris sobre el título de pantalla.
  static TextStyle get eyebrow => calmBodyFont(
        size: 12,
        weight: FontWeight.w700,
        color: CalmColors.textFaint,
      );
}

/// Textos de Material: los grandes con la fuente de títulos.
TextTheme _textTheme() {
  final base = GoogleFonts.interTextTheme();
  TextStyle? heading(TextStyle? style, [FontWeight weight = FontWeight.w700]) =>
      GoogleFonts.plusJakartaSans(textStyle: style, fontWeight: weight);

  return base
      .copyWith(
        displayLarge: heading(base.displayLarge),
        displayMedium: heading(base.displayMedium),
        displaySmall: heading(base.displaySmall),
        headlineLarge: heading(base.headlineLarge),
        headlineMedium: heading(base.headlineMedium),
        headlineSmall: heading(base.headlineSmall),
        titleLarge: heading(base.titleLarge, FontWeight.w600),
      )
      .apply(bodyColor: CalmColors.text, displayColor: CalmColors.text);
}

/// Tarjeta de la guía: blanca, radio 24, borde fino y sombra suave.
final BoxDecoration calmCardDecoration = BoxDecoration(
  color: Colors.white,
  borderRadius: BorderRadius.circular(CalmRadius.card),
  border: Border.all(color: CalmColors.border),
  boxShadow: CalmShadows.card,
);

/// Degradado diagonal de los bloques destacados.
const LinearGradient calmHeroGradient = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [Color(0xFF0B2A5B), CalmColors.primary, Color(0xFF5B8DEF)],
  stops: [0, 0.6, 1],
);

/// Degradado de las tarjetas destacadas dentro de una vista (próxima cita).
/// Mantiene el texto blanco legible en toda su superficie.
const LinearGradient calmCardGradient = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [Color(0xFF2766E0), Color(0xFF123F9B)],
);

TextStyle _button(double size) =>
    GoogleFonts.inter(fontSize: size, fontWeight: FontWeight.w700);

/// Tema general: lo que Material dibuja solo (botones sueltos, diálogos,
/// hojas, calendario) usa la misma tipografía, colores y radios. Los
/// componentes propios aplican el resto de la guía.
ThemeData calmTheme() => ThemeData(
      useMaterial3: true,
      primaryColor: CalmColors.primary,
      colorScheme: ColorScheme.fromSeed(
        seedColor: CalmColors.primary,
        primary: CalmColors.primary,
      ),
      scaffoldBackgroundColor: CalmColors.background,
      textTheme: _textTheme(),
      // Cursor y selección de texto con los colores de la marca.
      textSelectionTheme: const TextSelectionThemeData(
        cursorColor: CalmColors.primary,
        selectionColor: Color(0x331F5FE0),
        selectionHandleColor: CalmColors.primary,
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: CalmColors.text,
          borderRadius: BorderRadius.circular(CalmRadius.iconBox),
        ),
        textStyle: calmBodyFont(size: 12, color: Colors.white),
      ),
      // Estados: al pasar el ratón y al enfocar, azul claro.
      hoverColor: const Color(0x0F1F5FE0),
      focusColor: const Color(0x291F5FE0),
      splashColor: const Color(0x141F5FE0),
      highlightColor: const Color(0x0A1F5FE0),
      dividerTheme: const DividerThemeData(color: CalmColors.border),
      appBarTheme: AppBarTheme(
        backgroundColor: CalmColors.background,
        surfaceTintColor: Colors.transparent,
        foregroundColor: CalmColors.text,
        elevation: 0,
        titleTextStyle: CalmType.heading,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          disabledBackgroundColor: CalmColors.primaryDisabled,
          disabledForegroundColor: Colors.white,
          shape: const StadiumBorder(),
          textStyle: _button(14),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: CalmColors.primary,
          disabledForegroundColor: CalmColors.disabledText,
          shape: const StadiumBorder(),
          textStyle: _button(14),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: CalmColors.primary,
          side: const BorderSide(color: CalmColors.primary, width: 1.5),
          shape: const StadiumBorder(),
          textStyle: _button(14),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(CalmRadius.button),
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
      ),
      datePickerTheme: const DatePickerThemeData(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        headerBackgroundColor: Color(0xFF0B2A5B),
        headerForegroundColor: Colors.white,
      ),
      pageTransitionsTheme: calmPageTransitions,
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: CalmColors.primary,
        strokeCap: StrokeCap.round,
      ),
    );
