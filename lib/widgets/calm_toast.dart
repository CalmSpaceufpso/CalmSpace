// Aviso animado de CalmSpace: baja desde arriba, dibuja su símbolo, se va solo
// y se puede cerrar tocándolo o deslizándolo hacia arriba.
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../screens/patient/patient_card.dart';
import '../theme/calm_theme.dart';
import 'calm_icon.dart';

enum CalmToastKind { success, error, info }

OverlayEntry? _current;

void _discard(OverlayEntry entry) {
  if (_current != entry) return;
  _current = null;
  entry
    ..remove()
    ..dispose();
}

/// Muestra un aviso sobre cualquier pantalla; sigue visible aunque la actual se
/// cierre. Uno nuevo reemplaza al anterior.
///
/// [leading] sustituye al símbolo del tipo (por ejemplo, una carita) y [accent]
/// a su color.
void showCalmToast(
  BuildContext context,
  String title, {
  String? message,
  CalmToastKind kind = CalmToastKind.success,
  Widget? leading,
  Color? accent,
}) {
  final overlay = Overlay.maybeOf(context, rootOverlay: true);
  if (overlay == null) return;

  final previous = _current;
  if (previous != null) _discard(previous);

  late final OverlayEntry entry;
  entry = OverlayEntry(
    builder: (_) => _CalmToast(
      title: title,
      message: message,
      kind: kind,
      leading: leading,
      accent: accent ??
          switch (kind) {
            CalmToastKind.success => CalmColors.aqua,
            CalmToastKind.error => CalmColors.coral,
            CalmToastKind.info => CalmColors.primary,
          },
      onClosed: () => _discard(entry),
    ),
  );
  _current = entry;
  overlay.insert(entry);
}

class _CalmToast extends StatefulWidget {
  const _CalmToast({
    required this.title,
    required this.message,
    required this.kind,
    required this.leading,
    required this.accent,
    required this.onClosed,
  });

  final String title;
  final String? message;
  final CalmToastKind kind;
  final Widget? leading;
  final Color accent;
  final VoidCallback onClosed;

  @override
  State<_CalmToast> createState() => _CalmToastState();
}

class _CalmToastState extends State<_CalmToast> with TickerProviderStateMixin {
  /// Entrada y salida de la tarjeta.
  late final AnimationController _enter = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 520),
    reverseDuration: const Duration(milliseconds: 240),
  );

  /// Animación del símbolo.
  late final AnimationController _symbol = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  /// Tiempo en pantalla; mueve la barra inferior. Se conserva aunque el
  /// sistema pida menos animaciones.
  late final AnimationController _life = AnimationController(
    vsync: this,
    duration: Duration(
      milliseconds: widget.kind == CalmToastKind.error ? 4500 : 3200,
    ),
    animationBehavior: AnimationBehavior.preserve,
  );

  late final CurvedAnimation _motion = CurvedAnimation(
    parent: _enter,
    curve: Curves.easeOutBack,
    reverseCurve: Curves.easeInCubic,
  );

  bool _closing = false;

  @override
  void initState() {
    super.initState();
    _enter.forward();
    _symbol.forward();
    _life.forward().whenComplete(_close);
  }

  @override
  void dispose() {
    _motion.dispose();
    _enter.dispose();
    _symbol.dispose();
    _life.dispose();
    super.dispose();
  }

  Future<void> _close() async {
    if (_closing || !mounted) return;
    _closing = true;
    _life.stop();
    await _enter.reverse();
    if (mounted) widget.onClosed();
  }

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: MediaQuery.paddingOf(context).top + 12,
      left: 16,
      right: 16,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: SlideTransition(
            position: Tween(begin: const Offset(0, -1.5), end: Offset.zero)
                .animate(_motion),
            child: FadeTransition(
              opacity: _enter.drive(
                CurveTween(curve: const Interval(0, 0.5)),
              ),
              child: ScaleTransition(
                scale: Tween(begin: 0.9, end: 1.0).animate(_motion),
                child: Dismissible(
                  key: const ValueKey('calm-toast'),
                  direction: DismissDirection.up,
                  resizeDuration: null,
                  onDismissed: (_) => widget.onClosed(),
                  child: GestureDetector(onTap: _close, child: _card()),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _card() {
    final message = widget.message;
    final radius = BorderRadius.circular(22);

    return Material(
      type: MaterialType.transparency,
      child: Semantics(
        liveRegion: true,
        container: true,
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: radius,
            boxShadow: const [
              BoxShadow(
                color: Color(0x2E1E468C),
                blurRadius: 28,
                offset: Offset(0, 12),
              ),
            ],
          ),
          // Borde por encima para que la barra quede recortada dentro.
          foregroundDecoration: BoxDecoration(
            borderRadius: radius,
            border: Border.all(color: CalmColors.border),
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 16, 13),
                child: Row(
                  children: [
                    _Badge(
                      animation: _symbol,
                      kind: widget.kind,
                      accent: widget.accent,
                      leading: widget.leading,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            widget.title,
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            style: patientTitle(size: 14, weight: FontWeight.w700),
                          ),
                          if (message != null) ...[
                            const SizedBox(height: 2),
                            Text(
                              message,
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                              style: patientSubtitle(size: 13),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: 3,
                child: AnimatedBuilder(
                  animation: _life,
                  builder: (context, _) => FractionallySizedBox(
                    alignment: Alignment.centerLeft,
                    widthFactor: 1 - _life.value,
                    child: ColoredBox(color: widget.accent),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Círculo que aparece con rebote, suelta una onda y dibuja su símbolo.
class _Badge extends StatelessWidget {
  const _Badge({
    required this.animation,
    required this.kind,
    required this.accent,
    required this.leading,
  });

  final Animation<double> animation;
  final CalmToastKind kind;
  final Color accent;
  final Widget? leading;

  static double _part(double value, double from, double to) =>
      ((value - from) / (to - from)).clamp(0.0, 1.0);

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: 56,
      child: AnimatedBuilder(
        animation: animation,
        builder: (context, _) {
          final t = animation.value;
          final pop = Curves.elasticOut.transform(_part(t, 0.05, 0.85));
          final ripple = Curves.easeOut.transform(_part(t, 0.2, 1));
          final draw = Curves.easeOutCubic.transform(_part(t, 0.3, 0.75));
          // Sacudida del error y balanceo de la campana, que se apagan.
          final swing = math.sin(_part(t, 0.3, 1) * math.pi * 5) *
              (1 - _part(t, 0.3, 1));

          Widget circle = leading ??
              Container(
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: accent,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: accent.withValues(alpha: 0.35),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: kind == CalmToastKind.info
                    ? Transform.rotate(
                        angle: swing * 0.45,
                        child: const CalmIcon('campana',
                            size: 22, color: Colors.white),
                      )
                    : CustomPaint(
                        size: const Size.square(22),
                        painter: _SymbolPainter(
                          cross: kind == CalmToastKind.error,
                          progress: draw,
                        ),
                      ),
              );
          if (kind == CalmToastKind.error) {
            circle = Transform.translate(
              offset: Offset(swing * 5, 0),
              child: circle,
            );
          }

          return Stack(
            alignment: Alignment.center,
            children: [
              if (ripple > 0 && ripple < 1)
                Container(
                  width: 40 + 16 * ripple,
                  height: 40 + 16 * ripple,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: accent.withValues(alpha: 0.6 * (1 - ripple)),
                      width: 2,
                    ),
                  ),
                ),
              Transform.scale(
                scale: pop,
                child: SizedBox.square(dimension: 42, child: circle),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Check o equis que se trazan poco a poco.
class _SymbolPainter extends CustomPainter {
  const _SymbolPainter({required this.cross, required this.progress});

  final bool cross;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final path = Path();
    if (cross) {
      path
        ..moveTo(w * 0.27, h * 0.27)
        ..lineTo(w * 0.73, h * 0.73)
        ..moveTo(w * 0.73, h * 0.27)
        ..lineTo(w * 0.27, h * 0.73);
    } else {
      path
        ..moveTo(w * 0.18, h * 0.52)
        ..lineTo(w * 0.41, h * 0.74)
        ..lineTo(w * 0.83, h * 0.30);
    }

    final paint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    // Cada trazo ocupa su parte del recorrido.
    final metrics = path.computeMetrics().toList();
    for (var i = 0; i < metrics.length; i++) {
      final part = (progress * metrics.length - i).clamp(0.0, 1.0);
      if (part == 0) continue;
      canvas.drawPath(
        metrics[i].extractPath(0, metrics[i].length * part),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_SymbolPainter old) =>
      old.progress != progress || old.cross != cross;
}
