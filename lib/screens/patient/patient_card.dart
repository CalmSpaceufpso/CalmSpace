// Estilos comunes del inicio del paciente.
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../auth/widgets/auth_widgets.dart';
import '../../widgets/calm_icon.dart';
import '../../theme/calm_theme.dart';
import '../../theme/calm_motion.dart';

const Color patientBackground = CalmColors.background;
const Color patientMuted = CalmColors.textFaint;

/// Margen lateral, separación entre tarjetas, relleno y radio del inicio.
const double patientMargin = 17;
const double patientGap = 14;
const double patientPadding = 14;
const double patientRadius = CalmRadius.card;

/// Títulos: desde 16 con la fuente de títulos; las filas, con la de texto.
TextStyle patientTitle({
  double size = 19,
  FontWeight weight = FontWeight.w600,
}) =>
    size >= 16
        ? calmHeadingFont(
            size: size, weight: weight, color: authDark, height: 1.3)
        : calmBodyFont(
            size: size, weight: weight, color: authDark, height: 1.3);

/// Texto de apoyo: 14/400.
TextStyle patientSubtitle({
  double size = 14,
  FontWeight weight = FontWeight.w400,
}) =>
    calmBodyFont(size: size, weight: weight, color: authGrey);

/// Tarjeta blanca redondeada con sombra suave.
class PatientCard extends StatelessWidget {
  const PatientCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(patientPadding),
  });

  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(patientRadius),
        border: Border.all(color: CalmColors.border),
        boxShadow: CalmShadows.card,
      ),
      child: child,
    );
  }
}

class PatientIconBox extends StatelessWidget {
  const PatientIconBox({
    super.key,
    required this.icon,
    this.size = 40,
    this.duotone = false,
  });

  /// Nombre de un icono de [CalmIcon].
  final String icon;
  final double size;
  final bool duotone;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: CalmColors.tint,
        borderRadius: BorderRadius.circular(CalmRadius.iconBox),
      ),
      child: CalmIcon(icon, size: size * 0.55, duotono: duotone),
    );
  }
}

/// Botón secundario de las tarjetas: tinte y 40 de alto.
class PatientButton extends StatelessWidget {
  const PatientButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.compact = false,
  });

  final String label;
  final VoidCallback onPressed;

  /// Versión de 32 de alto para listas.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      child: FilledButton(
      onPressed: onPressed,
      style: ButtonStyle(
        backgroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.pressed)
              ? CalmColors.tintPressed
              : CalmColors.tint,
        ),
        foregroundColor: const WidgetStatePropertyAll(CalmColors.primary),
        padding: WidgetStatePropertyAll(
            EdgeInsets.symmetric(horizontal: compact ? 12 : 14)),
        minimumSize: WidgetStatePropertyAll(Size(0, compact ? 32 : 40)),
        visualDensity: VisualDensity.standard,
      ),
      child: Text(label,
          style: GoogleFonts.inter(
              fontSize: compact ? 12.5 : 14, fontWeight: FontWeight.w700)),
    ),
    );
  }
}

/// Avatar con la inicial del nombre (las fotos se tratarán aparte).
class InitialAvatar extends StatelessWidget {
  const InitialAvatar({super.key, required this.name, required this.size});

  final String name;
  final double size;

  static final RegExp _title =
      RegExp(r'^dra?(\.\s*|\s+)', caseSensitive: false);

  /// Primera letra del nombre, sin contar "Dr." ni "Dra.".
  static String initialOf(String name) {
    final clean = name.trim().replaceFirst(_title, '').trim();
    return clean.isEmpty ? '?' : clean.characters.first.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: authBlue,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 2),
        boxShadow: const [
          BoxShadow(color: Color(0x1F001A66), blurRadius: 8),
        ],
      ),
      child: Text(
        initialOf(name),
        textScaler: TextScaler.noScaling,
        style: GoogleFonts.inter(
          fontSize: size * 0.42,
          fontWeight: FontWeight.w700,
          color: Colors.white,
        ),
      ),
    );
  }
}
