import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../theme/calm_motion.dart';
import '../../widgets/calm_logo.dart';
import '../../widgets/calm_underline.dart';
import '../../theme/calm_theme.dart';
import 'widgets/auth_widgets.dart' show authSide;

/// Primera pantalla sin sesión (Figma CALMSPACE #6:2210).
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  static const String _assets = 'assets/images/welcome';
  static const Color _top = Color(0xFF0A2E8A);
  static const Color _bottom = Color(0xFF2A6FF0);

  void _register(BuildContext context, String role) =>
      Navigator.pushNamed(context, '/register', arguments: role);

  @override
  Widget build(BuildContext context) {
    final safe = MediaQuery.paddingOf(context);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: _bottom,
        body: Stack(
              fit: StackFit.expand,
              children: [
                const _Background(),
                LayoutBuilder(
                  builder: (context, constraints) => SingleChildScrollView(
                    physics: const ClampingScrollPhysics(),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(minHeight: constraints.maxHeight),
                      child: Padding(
                        padding: EdgeInsets.symmetric(
                            horizontal: authSide(constraints.maxWidth)),
                        child: IntrinsicHeight(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            SizedBox(height: math.max(69.3, safe.top + 16)),
                            const _Entrance(order: 0, child: _Logo()),
                            const SizedBox(height: 57),
                            const _Entrance(order: 1, child: _Headline()),
                            // Espacio flexible: 116 px en el diseño de 852 px.
                            const SizedBox(height: 24),
                            const Spacer(flex: 92),
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 18.7),
                              child: Column(
                                children: [
                                  _Entrance(
                                    order: 2,
                                    child: Pressable(child: _RoleCard(
                                    title: 'Soy paciente',
                                    subtitle: 'Encuentra apoyo y agenda citas',
                                    icon: '$_assets/icono_paciente.svg',
                                    arrow: '$_assets/flecha_paciente.svg',
                                    onTap: () => _register(context, 'Paciente'),
                                  )),
                                  ),
                                  const SizedBox(height: 13.6),
                                  _Entrance(
                                    order: 3,
                                    child: Pressable(child: _RoleCard(
                                    title: 'Soy psicólogo',
                                    subtitle: 'Atiende y acompaña a tus pacientes',
                                    icon: '$_assets/icono_psicologo.svg',
                                    arrow: '$_assets/flecha_psicologo.svg',
                                    onTap: () => _register(context, 'Psicólogo'),
                                  )),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 35),
                            const _Entrance(order: 4, child: _LoginLink()),
                            SizedBox(height: 24 + safe.bottom),
                            const Spacer(flex: 52),
                          ],
                        ),
                      ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
      ),
    );
  }
}

/// Fondo del diseño: el SVG es más ancho que la pantalla (393 x 852) y
/// empieza 68.39 px a su izquierda. Se escala para cubrir todo el alto y ancho.
class _Background extends StatelessWidget {
  const _Background();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [WelcomeScreen._top, WelcomeScreen._bottom],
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
                  left: -68.39 * scale - overflowX,
                  top: 0,
                  width: 551.66 * scale,
                  height: 852 * scale,
                  child: _Drift(
                    child: SvgPicture.asset(
                      '${WelcomeScreen._assets}/fondo.svg',
                      fit: BoxFit.fill,
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// Entrada pausada de la primera pantalla: cada bloque sigue al anterior.
class _Entrance extends StatelessWidget {
  const _Entrance({required this.order, required this.child});

  final int order;
  final Widget child;

  @override
  Widget build(BuildContext context) => Reveal(
        order: order,
        step: const Duration(milliseconds: 120),
        duration: const Duration(milliseconds: 700),
        distance: 28,
        child: child,
      );
}

/// El fondo respira muy despacio, para dar profundidad.
class _Drift extends StatefulWidget {
  const _Drift({required this.child});

  final Widget child;

  @override
  State<_Drift> createState() => _DriftState();
}

class _DriftState extends State<_Drift> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 12),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    CalmMotion.reduced(context)
        ? _controller.stop()
        : _controller.repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(
      scale: _controller
          .drive(CurveTween(curve: Curves.easeInOutSine))
          .drive(Tween(begin: 1.0, end: 1.08)),
      child: widget.child,
    );
  }
}

class _Logo extends StatelessWidget {
  const _Logo();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SizedBox(
          width: 70.21,
          height: 69.3,
          child: Stack(
            children: [
              SvgPicture.asset('${WelcomeScreen._assets}/icono_fondo.svg'),
              // Logo de la app (Figma #30:2). El SVG original viene invertido
              // en vertical, igual que en Figma, donde también se voltea.
              const Center(
                child: CalmLogoDraw(width: 45.66, height: 40.75),
              ),
            ],
          ),
        ),
        // El nombre queda pegado al icono, como en el diseño.
        Text(
          'CalmSpace',
          style: calmHeadingFont(
            size: 23.71,
            color: Colors.white,
            height: 1.21,
          ),
        ),
      ],
    );
  }
}

class _Headline extends StatelessWidget {
  const _Headline();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // FittedBox evita cortes de línea distintos en pantallas angostas.
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              'Tu bienestar\nemocional,\nen buenas manos',
              style: calmHeadingFont(
                size: 31,
                color: Colors.white,
                height: 35.6 / 31,
              ),
            ),
          ),
          const SizedBox(height: 15),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              'Conecta con psicólogos certificados\ny cuida tu ánimo cada día',
              style: GoogleFonts.inter(
                fontSize: 16.41,
                color: Colors.white.withValues(alpha: 0.85),
                height: 22.75 / 16.41,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RoleCard extends StatelessWidget {
  const _RoleCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.arrow,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final String icon;
  final String arrow;
  final VoidCallback onTap;

  static const double _radius = 18.24;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(_radius);

    return Stack(
      clipBehavior: Clip.none,
      children: [
        // flutter_svg no dibuja el filtro de sombra del SVG; se replica aquí.
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: radius,
              boxShadow: const [
                BoxShadow(
                  color: Color(0x2E001A66),
                  offset: Offset(0, 2.74),
                  blurRadius: 12.76,
                  blurStyle: BlurStyle.outer,
                ),
              ],
            ),
          ),
        ),
        // El SVG incluye márgenes para la sombra alrededor de la tarjeta.
        Positioned(
          left: -13.2,
          right: -13.2,
          top: -10.5,
          bottom: -15.95,
          child: SvgPicture.asset(
            '${WelcomeScreen._assets}/tarjeta.svg',
            fit: BoxFit.fill,
          ),
        ),
        Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: radius,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 86.6),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(13.2, 12.75, 20, 12.75),
                child: Row(
                  children: [
                    SizedBox.square(
                      dimension: 61.09,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          SvgPicture.asset('${WelcomeScreen._assets}/tile.svg'),
                          SvgPicture.asset(icon),
                        ],
                      ),
                    ),
                    const SizedBox(width: 13.7),
                    Expanded(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: calmHeadingFont(
                              size: 18.24,
                              color: Colors.white,
                              height: 1.21,
                            ),
                          ),
                          const SizedBox(height: 4.5),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              subtitle,
                              style: GoogleFonts.inter(
                                fontSize: 13.68,
                                color: Colors.white.withValues(alpha: 0.9),
                                height: 1.21,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 4),
                    SvgPicture.asset(arrow),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _LoginLink extends StatelessWidget {
  const _LoginLink();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          '¿Ya tienes cuenta?',
          style: GoogleFonts.inter(
            fontSize: 15.5,
            color: Colors.white.withValues(alpha: 0.85),
            height: 1.21,
          ),
        ),
        TextButton(
          onPressed: () => Navigator.pushNamed(context, '/login'),
          style: TextButton.styleFrom(
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            minimumSize: Size.zero,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            visualDensity: VisualDensity.standard,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Inicia sesión',
                style: GoogleFonts.inter(
                  fontSize: 18.24,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                  height: 1.21,
                ),
              ),
              const SizedBox(height: 1),
              const CalmUnderline(width: 108.5, color: Colors.white),
            ],
          ),
        ),
      ],
    );
  }
}
