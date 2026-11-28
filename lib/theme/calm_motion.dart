// Movimiento de CalmSpace: tiempos, curvas, transición entre pantallas y las
// animaciones reutilizables.
//
// Reglas: lo que se usa muchas veces al día se mueve poco y rápido (menos de
// 300 ms); las entradas largas quedan para el arranque y la bienvenida. Con las
// animaciones reducidas del sistema no hay desplazamientos.
import 'package:flutter/material.dart';

abstract final class CalmMotion {
  /// Salida suave y decidida: responde al instante y frena con calma.
  static const Curve ease = Cubic(0.23, 1, 0.32, 1);

  /// Con un pequeño rebote, para lo que "encaja" en su sitio.
  static const Curve spring = Cubic(0.34, 1.35, 0.5, 1);

  static const Duration press = Duration(milliseconds: 130);
  static const Duration quick = Duration(milliseconds: 220);
  static const Duration slide = Duration(milliseconds: 320);

  static bool reduced(BuildContext context) =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false;
}

/// Transición entre pantallas. iOS y macOS conservan la suya, con el gesto de
/// volver.
const PageTransitionsTheme calmPageTransitions = PageTransitionsTheme(
  builders: {
    TargetPlatform.android: _CalmPageTransition(),
    TargetPlatform.windows: _CalmPageTransition(),
    TargetPlatform.linux: _CalmPageTransition(),
    TargetPlatform.fuchsia: _CalmPageTransition(),
    TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
    TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
  },
);

/// La pantalla nueva entra desde la derecha fundiéndose; la anterior se retira
/// un poco y se encoge, para dar profundidad.
class _CalmPageTransition extends PageTransitionsBuilder {
  const _CalmPageTransition();

  @override
  Duration get transitionDuration => const Duration(milliseconds: 380);

  @override
  Duration get reverseTransitionDuration => const Duration(milliseconds: 280);

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final enter = animation.drive(CurveTween(curve: CalmMotion.ease));
    if (CalmMotion.reduced(context)) {
      return FadeTransition(opacity: enter, child: child);
    }
    final leave =
        secondaryAnimation.drive(CurveTween(curve: CalmMotion.ease));

    return SlideTransition(
      position: leave.drive(
        Tween(begin: Offset.zero, end: const Offset(-0.06, 0)),
      ),
      child: ScaleTransition(
        scale: leave.drive(Tween(begin: 1.0, end: 0.96)),
        child: FadeTransition(
          opacity: animation.drive(
            CurveTween(curve: const Interval(0, 0.6, curve: Curves.easeOut)),
          ),
          child: SlideTransition(
            position: enter.drive(
              Tween(begin: const Offset(0.14, 0), end: Offset.zero),
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}

/// Entrada de un bloque: aparece subiendo. [order] lo retrasa un poco respecto
/// a los anteriores; a partir del sexto entran juntos. Se ve una sola vez.
class Reveal extends StatefulWidget {
  const Reveal({
    super.key,
    required this.child,
    this.order = 0,
    this.step = const Duration(milliseconds: 60),
    this.duration = const Duration(milliseconds: 420),
    this.distance = 18,
  });

  final Widget child;
  final int order;
  final Duration step;
  final Duration duration;
  final double distance;

  /// Envuelve las tarjetas de una columna; los espacios se quedan como están.
  static List<Widget> all(List<Widget> children) {
    var order = 0;
    return [
      for (final child in children)
        if (child is SizedBox)
          child
        else
          Reveal(key: child.key, order: order++, child: child),
    ];
  }

  @override
  State<Reveal> createState() => _RevealState();
}

class _RevealState extends State<Reveal>
    with SingleTickerProviderStateMixin, AutomaticKeepAliveClientMixin {
  /// En una lista no se destruye al salir de la vista: la entrada no se repite.
  @override
  bool get wantKeepAlive => true;

  late final Duration _delay = widget.step * widget.order.clamp(0, 5);
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: _delay + widget.duration,
  );
  late final Animation<double> _progress = _controller.drive(
    CurveTween(
      curve: Interval(
        _delay.inMicroseconds /
            (_delay + widget.duration).inMicroseconds,
        1,
        curve: CalmMotion.ease,
      ),
    ),
  );

  @override
  void initState() {
    super.initState();
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    if (CalmMotion.reduced(context)) return widget.child;
    return AnimatedBuilder(
      animation: _progress,
      child: widget.child,
      builder: (context, child) => Opacity(
        opacity: _progress.value.clamp(0.0, 1.0),
        child: Transform.translate(
          offset: Offset(0, widget.distance * (1 - _progress.value)),
          child: child,
        ),
      ),
    );
  }
}

/// Se hunde levemente mientras se toca. No consume el gesto: el botón de dentro
/// sigue funcionando igual.
class Pressable extends StatefulWidget {
  const Pressable({super.key, required this.child, this.scale = 0.97});

  final Widget child;
  final double scale;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  Offset? _start;

  void _release() {
    if (_start != null) setState(() => _start = null);
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: (event) => setState(() => _start = event.position),
      onPointerUp: (_) => _release(),
      onPointerCancel: (_) => _release(),
      // Al arrastrar para desplazar la lista se suelta.
      onPointerMove: (event) {
        final start = _start;
        if (start != null && (event.position - start).distance > 12) {
          _release();
        }
      },
      child: AnimatedScale(
        scale: _start != null && !CalmMotion.reduced(context)
            ? widget.scale
            : 1,
        duration: CalmMotion.press,
        curve: CalmMotion.ease,
        child: widget.child,
      ),
    );
  }
}

/// Pestañas que conservan su estado y entran con un fundido al cambiar.
class CalmTabStack extends StatefulWidget {
  const CalmTabStack({super.key, required this.index, required this.children});

  final int index;
  final List<Widget> children;

  @override
  State<CalmTabStack> createState() => _CalmTabStackState();
}

class _CalmTabStackState extends State<CalmTabStack>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: CalmMotion.slide,
    value: 1,
  );
  late final Animation<double> _enter =
      _controller.drive(CurveTween(curve: CalmMotion.ease));

  @override
  void didUpdateWidget(CalmTabStack oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.index != widget.index) _controller.forward(from: 0);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final still = CalmMotion.reduced(context);
    return AnimatedBuilder(
      animation: _enter,
      builder: (context, child) => Opacity(
        opacity: 0.2 + 0.8 * _enter.value,
        child: Transform.translate(
          offset: Offset(0, still ? 0 : 12 * (1 - _enter.value)),
          child: child,
        ),
      ),
      child: IndexedStack(
        index: widget.index,
        children: [
          for (final (i, child) in widget.children.indexed)
            // Las pestañas ocultas no animan: su entrada se ve al abrirlas.
            TickerMode(enabled: i == widget.index, child: child),
        ],
      ),
    );
  }
}

/// Texto que, si empieza por un número entero, cuenta hasta él.
class CountUp extends StatelessWidget {
  const CountUp(this.text, {super.key, this.style});

  final String text;
  final TextStyle? style;

  static final RegExp _leading = RegExp(r'^(\d+)(?![.,]\d)(.*)$');

  @override
  Widget build(BuildContext context) {
    final match = _leading.firstMatch(text);
    // Cifras del mismo ancho: el texto no salta mientras cuenta.
    final digits = (style ?? const TextStyle())
        .copyWith(fontFeatures: const [FontFeature.tabularFigures()]);
    if (match == null || CalmMotion.reduced(context)) {
      return Text(text, style: digits);
    }
    final target = int.parse(match.group(1)!);
    final rest = match.group(2)!;

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: target.toDouble()),
      duration: const Duration(milliseconds: 900),
      curve: CalmMotion.ease,
      builder: (context, value, _) => Text(
        '${value.round()}$rest',
        semanticsLabel: text,
        style: digits,
      ),
    );
  }
}
