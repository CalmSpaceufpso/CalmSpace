// "Estado de ánimo · 30 días" del detalle de un paciente.
import 'package:flutter/material.dart';

import '../../theme/calm_motion.dart';
import '../../theme/calm_theme.dart';
import '../mood/mood_faces.dart';
import '../mood/mood_history_screen.dart';
import '../patient/patient_card.dart';
import '../patient/patient_progress.dart';

const int _chartDays = 30;

/// Días consultados: la racha puede ser más larga que la gráfica.
const int _historyDays = 90;

/// Caritas que se dibujan sobre la línea.
const int _markers = 4;

class WellbeingCard extends StatefulWidget {
  const WellbeingCard({super.key, required this.patientId});

  final String patientId;

  @override
  State<WellbeingCard> createState() => _WellbeingCardState();
}

class _WellbeingCardState extends State<WellbeingCard> {
  late final Future<Map<String, List<MoodEntry>>> _days =
      MoodData.loadRangeOptimized(_historyDays - 1,
          patientId: widget.patientId);

  void _openAnalysis() => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => MoodHistoryScreen(patientId: widget.patientId),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return PatientCard(
      padding: EdgeInsets.zero,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: _openAnalysis,
          borderRadius: BorderRadius.circular(patientRadius),
          child: Padding(
            padding: const EdgeInsets.all(patientPadding),
            child: FutureBuilder<Map<String, List<MoodEntry>>>(
              future: _days,
              builder: (context, snapshot) => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const PatientIconBox(icon: 'grafica'),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text('Estado de ánimo · $_chartDays días',
                            style: patientTitle(size: 15)),
                      ),
                      // Abre el análisis detallado.
                      const Icon(Icons.chevron_right_rounded,
                          color: CalmColors.textFaint),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (!snapshot.hasData)
                    const Padding(
                      padding: EdgeInsets.all(36),
                      child: Center(
                          child: CircularProgressIndicator(
                              color: CalmColors.primary)),
                    )
                  else
                    ..._data(snapshot.data!),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _data(Map<String, List<MoodEntry>> days) {
    final now = DateTime.now();
    // Promedio de cada día con registros: posición (0 a 29) y valor.
    final points = <(int, double)>[];
    var count = 0, total = 0;
    for (var i = 0; i < _chartDays; i++) {
      final date =
          DateTime(now.year, now.month, now.day - (_chartDays - 1 - i));
      final entries = days[MoodData.keyFor(date)] ?? const <MoodEntry>[];
      if (entries.isEmpty) continue;
      final sum = entries.fold<int>(0, (value, e) => value + e.value);
      count += entries.length;
      total += sum;
      points.add((i, sum / entries.length));
    }
    final streak = MoodProgress.from(days, now).streak;
    final average = count == 0 ? null : (total / count).round().clamp(0, 4);

    return [
      if (points.isEmpty)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 24),
          child: Text('Sin registros en los últimos $_chartDays días.',
              textAlign: TextAlign.center, style: patientSubtitle()),
        )
      else
        SizedBox(height: 96, child: _Chart(points)),
      const SizedBox(height: 12),
      IntrinsicHeight(
        child: Row(
          children: [
            _stat(
              'Promedio',
              average == null ? '–' : MoodData.moods[average].label,
              color: average == null ? null : moodFaces[average].accent,
            ),
            const VerticalDivider(width: 1, color: CalmColors.border),
            _stat('Registros', '$count'),
            const VerticalDivider(width: 1, color: CalmColors.border),
            _stat('Racha', '$streak ${streak == 1 ? 'día' : 'días'}'),
          ],
        ),
      ),
    ];
  }

  Widget _stat(String label, String value, {Color? color}) => Expanded(
        child: Column(
          children: [
            Text(label, style: patientSubtitle(size: 13)),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                value,
                style: patientTitle(size: 17, weight: FontWeight.w700)
                    .copyWith(
                      color: color,
                    ),
              ),
            ),
          ],
        ),
      );
}

class _Chart extends StatelessWidget {
  const _Chart(this.points);

  final List<(int, double)> points;

  static const double _inset = 14;

  static Offset _position((int, double) point, Size size) => Offset(
        _inset +
            (size.width - _inset * 2) * point.$1 / (_chartDays - 1),
        // El 4 arriba y el 0 abajo, dejando sitio a las caritas.
        _inset + (size.height - _inset * 2) * (1 - point.$2 / 4),
      );

  /// Posiciones repartidas en las que se dibuja carita.
  Set<int> get _marked {
    if (points.length <= _markers) {
      return {for (var i = 0; i < points.length; i++) i};
    }
    return {
      for (var i = 0; i < _markers; i++)
        (i * (points.length - 1) / (_markers - 1)).round(),
    };
  }

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      // La línea se traza de izquierda a derecha.
      tween: Tween(begin: CalmMotion.reduced(context) ? 1.0 : 0.0, end: 1),
      duration: const Duration(milliseconds: 1100),
      curve: Curves.easeInOutCubic,
      builder: (context, drawn, _) => LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.biggest;
        final marked = _marked;

        return Stack(
          children: [
            Positioned.fill(
              child: ClipRect(
                clipper: _Reveal(drawn),
                child: CustomPaint(
                  painter: _LinePainter([
                    for (final p in points) _position(p, size),
                  ], marked),
                ),
              ),
            ),
            for (final i in marked)
              Positioned(
                left: _position(points[i], size).dx - 13,
                top: _position(points[i], size).dy - 13,
                // Cada carita aparece cuando la línea llega a ella.
                child: AnimatedScale(
                  scale: drawn * size.width >= _position(points[i], size).dx - 1
                      ? 1
                      : 0,
                  duration: CalmMotion.slide,
                  curve: CalmMotion.spring,
                  child: MoodFaceIcon(
                    points[i].$2.round().clamp(0, 4),
                    size: 26,
                  ),
                ),
              ),
          ],
        );
      },
    ),
    );
  }
}

/// Deja ver solo la parte ya trazada.
class _Reveal extends CustomClipper<Rect> {
  const _Reveal(this.fraction);

  final double fraction;

  @override
  Rect getClip(Size size) =>
      Rect.fromLTWH(0, 0, size.width * fraction, size.height);

  @override
  bool shouldReclip(_Reveal old) => old.fraction != fraction;
}

class _LinePainter extends CustomPainter {
  const _LinePainter(this.points, this.marked);

  final List<Offset> points;
  final Set<int> marked;

  @override
  void paint(Canvas canvas, Size size) {
    final guide = Paint()
      ..color = const Color(0xFFD3DCEC)
      ..strokeWidth = 1.2;
    for (final i in marked) {
      for (var y = points[i].dy + 16; y < size.height; y += 8) {
        canvas.drawLine(
            Offset(points[i].dx, y), Offset(points[i].dx, y + 4), guide);
      }
    }
    if (points.length < 2) return;

    final line = Path()..moveTo(points.first.dx, points.first.dy);
    for (var i = 1; i < points.length; i++) {
      final a = points[i - 1], b = points[i];
      final middle = (a.dx + b.dx) / 2;
      line.cubicTo(middle, a.dy, middle, b.dy, b.dx, b.dy);
    }

    final area = Path.from(line)
      ..lineTo(points.last.dx, size.height)
      ..lineTo(points.first.dx, size.height)
      ..close();
    canvas.drawPath(
      area,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0x261F5FE0), Color(0x001F5FE0)],
        ).createShader(Offset.zero & size),
    );
    canvas.drawPath(
      line,
      Paint()
        ..color = CalmColors.primary
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_LinePainter old) => true;
}
