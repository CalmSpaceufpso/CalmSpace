// Piezas comunes de las pantallas de registro (Figma CALMSPACE).
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:google_fonts/google_fonts.dart';

const Color authBlue = Color(0xFF1F5FE0);
const Color authDark = Color(0xFF0B1F3A);
const Color authGrey = Color(0xFF5B6B82);

/// Fondo azul, cabecera y hoja clara con desplazamiento.
class AuthStepLayout extends StatelessWidget {
  const AuthStepLayout({
    super.key,
    required this.backgroundAsset,
    required this.backgroundLeft,
    required this.backgroundWidth,
    required this.header,
    required this.sheetPadding,
    required this.child,
  });

  final String backgroundAsset;

  /// Píxeles del SVG que quedan a la izquierda de la pantalla del diseño.
  final double backgroundLeft;

  /// Ancho total del SVG; su alto es el del diseño (852).
  final double backgroundWidth;
  final Widget header;
  final EdgeInsets sheetPadding;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final safe = MediaQuery.paddingOf(context);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: Colors.white,
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 430),
            child: Stack(
              fit: StackFit.expand,
              children: [
                _Background(
                  asset: backgroundAsset,
                  left: backgroundLeft,
                  width: backgroundWidth,
                ),
                LayoutBuilder(
                  builder: (context, constraints) => SingleChildScrollView(
                    physics: const ClampingScrollPhysics(),
                    child: ConstrainedBox(
                      constraints:
                          BoxConstraints(minHeight: constraints.maxHeight),
                      child: IntrinsicHeight(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            header,
                            Expanded(
                              child: Container(
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF8FAFD),
                                  borderRadius: BorderRadius.circular(27.35),
                                  boxShadow: const [
                                    BoxShadow(
                                      color: Color(0x1F001A66),
                                      offset: Offset(0, -1.82),
                                      blurRadius: 18.24,
                                    ),
                                  ],
                                ),
                                padding: sheetPadding,
                                child: child,
                              ),
                            ),
                            SizedBox(height: 20 + safe.bottom),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// El SVG es más ancho que la pantalla (393 x 852); se escala para cubrir todo
/// el alto y ancho.
class _Background extends StatelessWidget {
  const _Background({
    required this.asset,
    required this.left,
    required this.width,
  });

  final String asset;
  final double left;
  final double width;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF0A2E8A), Color(0xFF2A6FF0)],
        ),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final scale = math.max(
            constraints.maxWidth / 393,
            constraints.maxHeight / 852,
          );
          final overflowX = (393 * scale - constraints.maxWidth) / 2;
          return ClipRect(
            child: Stack(
              children: [
                Positioned(
                  left: -left * scale - overflowX,
                  top: 0,
                  width: width * scale,
                  height: 852 * scale,
                  child: SvgPicture.asset(asset, fit: BoxFit.fill),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// Botón atrás, indicador "Paso n de 2", barra de progreso y título.
/// Las distancias se miden desde la parte superior del botón atrás.
class AuthStepHeader extends StatelessWidget {
  const AuthStepHeader({
    super.key,
    required this.stepLabel,
    required this.title,
    required this.titleSize,
    required this.designTop,
    required this.progressOffset,
    required this.titleOffset,
    required this.height,
    required this.firstBarWidth,
    required this.secondBarWidth,
    required this.barGap,
    required this.secondBarActive,
    this.badge,
    this.badgeOffset = 0,
  });

  /// Etiqueta opcional centrada entre la barra y el título.
  final Widget? badge;
  final double badgeOffset;
  final String stepLabel;
  final String title;
  final double titleSize;
  final double designTop;
  final double progressOffset;
  final double titleOffset;

  /// Alto desde el botón atrás hasta el inicio de la hoja.
  final double height;
  final double firstBarWidth;
  final double secondBarWidth;
  final double barGap;
  final bool secondBarActive;

  @override
  Widget build(BuildContext context) {
    final top = math.max(designTop, MediaQuery.paddingOf(context).top + 8);

    Widget bar(double width, bool active) => Container(
          width: width,
          height: 6.38,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: active ? 1 : 0.3),
            borderRadius: BorderRadius.circular(3.19),
          ),
        );

    return SizedBox(
      height: top + height,
      child: Stack(
        children: [
          Positioned(
            left: 21.9,
            top: top,
            child: Semantics(
              button: true,
              label: 'Volver',
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: () => Navigator.maybePop(context),
                  child: SvgPicture.asset(
                      'assets/images/register/boton_atras.svg'),
                ),
              ),
            ),
          ),
          Positioned(
            right: 22.8,
            top: top + 11.8,
            child: Text(
              stepLabel,
              style: GoogleFonts.inter(
                fontSize: 12.77,
                color: Colors.white.withValues(alpha: 0.9),
                height: 1.21,
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            top: top + progressOffset,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                bar(firstBarWidth, true),
                SizedBox(width: barGap),
                bar(secondBarWidth, secondBarActive),
              ],
            ),
          ),
          if (badge != null)
            Positioned(
              left: 16,
              right: 16,
              top: top + badgeOffset,
              child: Center(child: badge),
            ),
          Positioned(
            left: 16,
            right: 16,
            top: top + titleOffset,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                title,
                style: GoogleFonts.inter(
                  fontSize: titleSize,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                  height: 1.21,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Botón azul con flecha. Con [onPressed] nulo queda deshabilitado.
class AuthPrimaryButton extends StatelessWidget {
  const AuthPrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.height = 48.33,
    this.fontSize = 17.32,
    this.isLoading = false,
    this.showArrow = true,
    this.loadingLabel = 'Creando tu cuenta',
  });

  final String label;
  final VoidCallback? onPressed;
  final double height;
  final double fontSize;
  final bool isLoading;
  final bool showArrow;

  /// Texto que anuncian los lectores de pantalla mientras carga.
  final String loadingLabel;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(height / 2);

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF2F6FEF), authBlue],
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x4D1F5FE0),
            offset: Offset(0, 3.65),
            blurRadius: 16.42,
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onPressed,
          borderRadius: radius,
          child: SizedBox(
            height: height,
            child: isLoading
                ? Center(
                    child: SizedBox.square(
                      dimension: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: Colors.white,
                        semanticsLabel: loadingLabel,
                      ),
                    ),
                  )
                : Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        label,
                        style: GoogleFonts.inter(
                          fontSize: fontSize,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                      if (showArrow) ...[
                        const SizedBox(width: 11),
                        SvgPicture.asset(
                            'assets/images/register/flecha_continuar.svg'),
                      ],
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

/// Check de validación o selección: círculo azul con check blanco (22 px).
class AuthCheck extends StatelessWidget {
  const AuthCheck({super.key, this.semanticLabel, this.size = 22});

  final String? semanticLabel;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: const BoxDecoration(color: authBlue, shape: BoxShape.circle),
      child: Icon(
        Icons.check_rounded,
        size: size * 14 / 22,
        color: Colors.white,
        semanticLabel: semanticLabel,
      ),
    );
  }
}

/// Etiqueta "Registro profesional" de la cabecera del psicólogo.
class ProfessionalBadge extends StatelessWidget {
  const ProfessionalBadge({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 34,
      padding: const EdgeInsets.symmetric(horizontal: 13),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(17),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          // El mismo estetoscopio de la Bienvenida, en blanco.
          SvgPicture.asset(
            'assets/images/welcome/icono_psicologo.svg',
            height: 20,
            colorFilter:
                const ColorFilter.mode(Colors.white, BlendMode.srcIn),
          ),
          const SizedBox(width: 6),
          Text(
            'Registro profesional',
            style: GoogleFonts.inter(
              fontSize: 13.4,
              fontWeight: FontWeight.w700,
              color: Colors.white,
              height: 1.21,
            ),
          ),
        ],
      ),
    );
  }
}
