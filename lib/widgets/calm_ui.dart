// Componentes compartidos del sistema de diseño de CalmSpace. Una pantalla
// nueva debe salir de aquí (y de calm_theme.dart) antes de crear estilos.
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../theme/calm_motion.dart';
import '../theme/calm_theme.dart';
import 'calm_icon.dart';
import 'calm_logo.dart';

/// Margen lateral de las pantallas; en anchas el contenido no pasa de 560.
double calmSide(BuildContext context) {
  final width = MediaQuery.sizeOf(context).width;
  return width > 594 ? (width - 560) / 2 : CalmSpace.page;
}

/// Botón circular de volver.
class CalmBackButton extends StatelessWidget {
  const CalmBackButton({
    super.key,
    this.onPressed,
    this.color = CalmColors.tint,
  });

  /// Sin él vuelve a la pantalla anterior.
  final VoidCallback? onPressed;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color,
      shape: const CircleBorder(),
      child: IconButton(
        tooltip: 'Volver',
        icon: const CalmIcon('atras', size: 22),
        onPressed: onPressed ?? () => Navigator.maybePop(context),
      ),
    );
  }
}

/// Cabecera interna: volver, antetítulo, título y una acción opcional.
class CalmHeader extends StatelessWidget {
  const CalmHeader({
    super.key,
    required this.title,
    this.eyebrow,
    this.showBack = true,
    this.action,
  });

  final String title;
  final String? eyebrow;
  final bool showBack;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        if (showBack) ...[
          const CalmBackButton(),
          const SizedBox(width: 14),
        ],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (eyebrow != null)
                Text(eyebrow!.toUpperCase(), style: CalmType.eyebrow),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(title, style: CalmType.display),
              ),
            ],
          ),
        ),
        if (action != null) action!,
      ],
    );
  }
}

/// Buscador de la guía: blanco, radio 28 y sombra suave.
class CalmSearchField extends StatelessWidget {
  const CalmSearchField({
    super.key,
    required this.hint,
    required this.onChanged,
    this.boxedIcon = false,
  });

  final String hint;
  final ValueChanged<String> onChanged;

  /// La lupa en un recuadro azul claro.
  final bool boxedIcon;

  @override
  Widget build(BuildContext context) {
    OutlineInputBorder border([Color? color]) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(CalmRadius.button),
          borderSide: color == null
              ? BorderSide.none
              : BorderSide(color: color, width: 1.8),
        );

    const icon = CalmIcon('buscar', size: 21, active: false);

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(CalmRadius.button),
        boxShadow: CalmShadows.soft,
      ),
      child: TextField(
        onChanged: onChanged,
        textInputAction: TextInputAction.search,
        style: GoogleFonts.inter(fontSize: 15, color: CalmColors.text),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle:
              GoogleFonts.inter(fontSize: 14, color: CalmColors.textFaint),
          prefixIcon: boxedIcon
              ? Padding(
                  padding: const EdgeInsets.only(left: 8, right: 12),
                  child: Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: CalmColors.tint,
                      borderRadius:
                          BorderRadius.circular(CalmRadius.iconBox),
                    ),
                    child: const CalmIcon('buscar', size: 21),
                  ),
                )
              : const Padding(
                  padding: EdgeInsets.only(left: 18, right: 10),
                  child: icon,
                ),
          prefixIconConstraints:
              const BoxConstraints(minWidth: 49, minHeight: 48),
          filled: true,
          fillColor: Colors.white,
          hoverColor: Colors.transparent,
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(vertical: 15),
          enabledBorder: border(),
          focusedBorder: border(CalmColors.primary),
        ),
      ),
    );
  }
}

/// Campo de varias líneas: relleno, radio 16 y contador.
InputDecoration calmMultilineDecoration(String hint) {
  OutlineInputBorder border([Color? color]) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(CalmRadius.field),
        borderSide: color == null
            ? BorderSide.none
            : BorderSide(color: color, width: 1.8),
      );

  return InputDecoration(
    hintText: hint,
    hintStyle: CalmType.body.copyWith(color: CalmColors.textFaint),
    filled: true,
    fillColor: CalmColors.fill,
    hoverColor: Colors.transparent,
    contentPadding: const EdgeInsets.all(16),
    counterStyle: CalmType.caption,
    enabledBorder: border(),
    focusedBorder: border(CalmColors.primary),
  );
}

/// Tarjeta de estado vacío o de error, con una acción opcional.
class CalmStateCard extends StatelessWidget {
  const CalmStateCard({
    super.key,
    required this.text,
    this.title,
    this.icon = 'ayuda',
    this.action,
    this.onAction,
  });

  final String? title;
  final String text;

  /// Nombre de un icono de [CalmIcon].
  final String icon;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
      decoration: calmCardDecoration,
      child: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: CalmColors.tint,
              borderRadius: BorderRadius.circular(16),
            ),
            child: CalmIcon(icon, size: 28, duotono: true),
          ),
          const SizedBox(height: CalmSpace.md),
          if (title != null) ...[
            Text(title!, textAlign: TextAlign.center, style: CalmType.heading),
            const SizedBox(height: CalmSpace.xs),
          ],
          Text(text, textAlign: TextAlign.center, style: CalmType.body),
          if (action != null && onAction != null) ...[
            const SizedBox(height: CalmSpace.md),
            FilledButton(
              onPressed: onAction,
              style: FilledButton.styleFrom(
                backgroundColor: CalmColors.tint,
                foregroundColor: CalmColors.primary,
              ),
              child: Text(action!),
            ),
          ],
        ],
      ),
    );
  }
}

/// Significado de una píldora de estado, con los colores de la guía.
enum CalmTone {
  scheduled(Color(0xFFE8F0FF), Color(0xFF1F5FE0)),
  success(Color(0xFFD5F1EC), Color(0xFF14806A)),
  pending(Color(0xFFF8E6D2), Color(0xFF9A5F22)),
  danger(Color(0xFFFADFD9), Color(0xFFB9472E)),
  neutral(Color(0xFFF1F4FA), Color(0xFF5B6B82));

  const CalmTone(this.background, this.foreground);

  final Color background;
  final Color foreground;
}

class CalmPill extends StatelessWidget {
  const CalmPill(this.label, {super.key, required this.tone});

  final String label;
  final CalmTone tone;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: tone.background,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        label,
        style: GoogleFonts.inter(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: tone.foreground,
        ),
      ),
    );
  }
}

/// Bloque destacado de la marca: degradado azul con el logo de fondo. Es el
/// elemento que distingue las cabeceras importantes; no usarlo en listas.
class CalmHero extends StatelessWidget {
  const CalmHero({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.borderRadius =
        const BorderRadius.all(Radius.circular(CalmRadius.card)),
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final BorderRadius borderRadius;

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        gradient: calmHeroGradient,
        boxShadow: CalmShadows.button,
      ),
      child: Stack(
        children: [
          // Marca de agua del logo, asomando por la esquina.
          Positioned(
            right: -34,
            top: -26,
            child: ExcludeSemantics(
              child: CustomPaint(
                size: const Size(170, 152),
                painter: CalmLogoPainter(
                  progress: const AlwaysStoppedAnimation(1),
                  color: Colors.white.withValues(alpha: 0.09),
                ),
              ),
            ),
          ),
          Padding(padding: padding, child: child),
        ],
      ),
    );
  }
}

/// Carga a pantalla completa.
class CalmLoading extends StatelessWidget {
  const CalmLoading({super.key});

  @override
  Widget build(BuildContext context) => const Center(
        child: Padding(
          padding: EdgeInsets.all(32),
          child: CalmLoader(size: 52),
        ),
      );
}

/// Esqueleto de una lista mientras llegan los datos: un brillo recorre las
/// filas.
class CalmSkeletonList extends StatefulWidget {
  const CalmSkeletonList({super.key, this.rows = 4, this.framed = true});

  final int rows;

  /// Dentro de una tarjeta no lleva la suya.
  final bool framed;

  @override
  State<CalmSkeletonList> createState() => _CalmSkeletonListState();
}

class _CalmSkeletonListState extends State<CalmSkeletonList>
    with SingleTickerProviderStateMixin {
  late final AnimationController _shine = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1300),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    CalmMotion.reduced(context) ? _shine.stop() : _shine.repeat();
  }

  @override
  void dispose() {
    _shine.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    Widget block(double width, double height, [double radius = 8]) =>
        Container(
          width: width,
          height: height,
          decoration: BoxDecoration(
            color: CalmColors.emptyBar,
            borderRadius: BorderRadius.circular(radius),
          ),
        );

    final rows = Column(
      children: [
        for (var i = 0; i < widget.rows; i++)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Row(
              children: [
                block(48, 48, 24),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      FractionallySizedBox(
                        widthFactor: 0.62,
                        child: block(double.infinity, 12),
                      ),
                      const SizedBox(height: 10),
                      FractionallySizedBox(
                        widthFactor: 0.4,
                        child: block(double.infinity, 10),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    );

    return Semantics(
      label: 'Cargando',
      child: Container(
        padding: EdgeInsets.symmetric(
            horizontal: widget.framed ? 14 : 0, vertical: 6),
        decoration: widget.framed ? calmCardDecoration : null,
        child: AnimatedBuilder(
          animation: _shine,
          child: rows,
          builder: (context, child) => ShaderMask(
            blendMode: BlendMode.srcATop,
            shaderCallback: (bounds) {
              final at = _shine.value * 3 - 1.5;
              return LinearGradient(
                begin: Alignment(at - 0.6, 0),
                end: Alignment(at + 0.6, 0),
                transform: const GradientRotation(math.pi / 14),
                colors: [
                  Colors.white.withValues(alpha: 0),
                  Colors.white.withValues(alpha: 0.75),
                  Colors.white.withValues(alpha: 0),
                ],
              ).createShader(bounds);
            },
            child: child,
          ),
        ),
      ),
    );
  }
}
