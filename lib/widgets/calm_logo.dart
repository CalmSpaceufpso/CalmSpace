// El logo animado: se dibuja, respira mientras algo carga y abre la app.
import 'dart:math' as math;
import 'dart:ui' show PathMetric;

import 'package:flutter/material.dart';

import '../theme/calm_motion.dart';
import '../theme/calm_theme.dart';
import 'calm_logo_path.dart';

/// Logo en el estado [progress]: de 0 a 1 se traza el contorno y se rellena.
class CalmLogoPainter extends CustomPainter {
  CalmLogoPainter({required this.progress, required this.color})
      : super(repaint: progress);

  final Animation<double> progress;
  final Color color;

  static final Path _path = calmLogoPath();
  static final List<PathMetric> _metrics = _path.computeMetrics().toList();

  @override
  void paint(Canvas canvas, Size size) {
    final t = progress.value.clamp(0.0, 1.0);
    final scale = math.min(
      size.width / calmLogoSize.width,
      size.height / calmLogoSize.height,
    );
    canvas
      ..translate(
        (size.width - calmLogoSize.width * scale) / 2,
        // Volteado en vertical, como en el diseño.
        (size.height + calmLogoSize.height * scale) / 2,
      )
      ..scale(scale, -scale);

    final draw = Curves.easeInOutCubic.transform((t / 0.75).clamp(0.0, 1.0));
    final fill = Curves.easeOut.transform(((t - 0.55) / 0.45).clamp(0.0, 1.0));

    if (fill < 1) {
      final stroke = Paint()
        ..color = color.withValues(alpha: 1 - fill)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6 / scale
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
      for (final metric in _metrics) {
        canvas.drawPath(metric.extractPath(0, metric.length * draw), stroke);
      }
    }
    if (fill > 0) {
      canvas.drawPath(_path, Paint()..color = color.withValues(alpha: fill));
    }
  }

  @override
  bool shouldRepaint(CalmLogoPainter old) =>
      old.progress != progress || old.color != color;
}

/// El logo se dibuja una vez al aparecer.
class CalmLogoDraw extends StatefulWidget {
  const CalmLogoDraw({
    super.key,
    required this.width,
    required this.height,
    this.color = Colors.white,
    this.duration = const Duration(milliseconds: 1500),
  });

  final double width;
  final double height;
  final Color color;
  final Duration duration;

  @override
  State<CalmLogoDraw> createState() => _CalmLogoDrawState();
}

class _CalmLogoDrawState extends State<CalmLogoDraw>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller =
      AnimationController(vsync: this, duration: widget.duration);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (CalmMotion.reduced(context)) {
      _controller.value = 1;
    } else if (_controller.isDismissed) {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Logo de CalmSpace',
      child: CustomPaint(
        size: Size(widget.width, widget.height),
        painter:
            CalmLogoPainter(progress: _controller, color: widget.color),
      ),
    );
  }
}

/// Indicador de carga de la marca: el logo respira y suelta ondas suaves.
class CalmLoader extends StatefulWidget {
  const CalmLoader({super.key, this.size = 64});

  final double size;

  @override
  State<CalmLoader> createState() => _CalmLoaderState();
}

class _CalmLoaderState extends State<CalmLoader>
    with SingleTickerProviderStateMixin {
  late final AnimationController _breath = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    CalmMotion.reduced(context) ? _breath.stop() : _breath.repeat();
  }

  @override
  void dispose() {
    _breath.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = widget.size;

    return Semantics(
      label: 'Cargando',
      child: SizedBox.square(
        dimension: size * 1.8,
        child: AnimatedBuilder(
          animation: _breath,
          child: CustomPaint(
            size: Size.square(size * 0.58),
            painter: CalmLogoPainter(
              progress: const AlwaysStoppedAnimation(1),
              color: Colors.white,
            ),
          ),
          builder: (context, logo) {
            final t = _breath.value;
            final pulse = (1 - math.cos(t * 2 * math.pi)) / 2;

            return Stack(
              alignment: Alignment.center,
              children: [
                // Dos ondas desfasadas.
                for (final phase in [t, (t + 0.5) % 1])
                  Container(
                    width: size * (1 + 0.8 * phase),
                    height: size * (1 + 0.8 * phase),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: CalmColors.primary
                          .withValues(alpha: 0.14 * (1 - phase)),
                    ),
                  ),
                Transform.scale(
                  scale: 0.94 + 0.08 * pulse,
                  child: Container(
                    width: size,
                    height: size,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      gradient: calmPrimaryGradient,
                      borderRadius: BorderRadius.circular(size * 0.32),
                      boxShadow: CalmShadows.button,
                    ),
                    child: logo,
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Presentación al abrir la app, encima de la primera pantalla: el logo se
/// dibuja, aparece el nombre y todo se abre hacia lo que hay debajo.
class CalmSplash extends StatefulWidget {
  const CalmSplash({super.key, required this.child});

  final Widget child;

  @override
  State<CalmSplash> createState() => _CalmSplashState();
}

class _CalmSplashState extends State<CalmSplash>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2300),
  );

  /// A partir de aquí se desvanece y la pantalla de debajo empieza a moverse.
  static const double _exit = 0.8;

  bool _revealing = false;
  bool _done = false;

  @override
  void initState() {
    super.initState();
    _controller.addListener(() {
      if (!_revealing && _controller.value >= _exit) {
        setState(() => _revealing = true);
      }
    });
    _controller.forward().whenComplete(() {
      if (mounted) setState(() => _done = true);
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Con animaciones reducidas no hay presentación.
    if (CalmMotion.reduced(context) && !_done) {
      _controller.stop();
      _revealing = _done = true;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Animation<double> _part(double from, double to, [Curve? curve]) =>
      _controller.drive(CurveTween(
          curve: Interval(from, to, curve: curve ?? CalmMotion.ease)));

  @override
  Widget build(BuildContext context) {
    return Stack(
      textDirection: TextDirection.ltr,
      fit: StackFit.expand,
      children: [
        TickerMode(enabled: _revealing, child: widget.child),
        if (!_done) _overlay(),
      ],
    );
  }

  Widget _overlay() {
    final name = _part(0.42, 0.68);
    final out = _part(_exit, 1, Curves.easeInOutCubic);

    return FadeTransition(
      opacity: out.drive(Tween(begin: 1.0, end: 0.0)),
      child: ScaleTransition(
        scale: out.drive(Tween(begin: 1.0, end: 1.12)),
        child: DecoratedBox(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF0A2E8A), Color(0xFF2A6FF0)],
            ),
          ),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CustomPaint(
                  size: const Size(124, 112),
                  painter: CalmLogoPainter(
                    progress: _part(0.04, 0.66, Curves.linear),
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 22),
                FadeTransition(
                  opacity: name,
                  child: SlideTransition(
                    position: name.drive(
                      Tween(begin: const Offset(0, 0.5), end: Offset.zero),
                    ),
                    child: Text(
                      'CalmSpace',
                      style: calmHeadingFont(size: 30, color: Colors.white)
                          .copyWith(decoration: TextDecoration.none),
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
