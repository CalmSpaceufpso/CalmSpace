// Gráfica semanal de ánimo: un punto por día, de lunes a domingo.
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../theme/calm_theme.dart';
import 'mood_faces.dart';
import 'mood_history_screen.dart';

class MoodWeekChart extends StatefulWidget {
  const MoodWeekChart({super.key, required this.averages});

  /// Siete valores (0 a 4), de lunes a domingo; nulo sin registros.
  final List<double?> averages;

  @override
  State<MoodWeekChart> createState() => _MoodWeekChartState();
}

class _MoodWeekChartState extends State<MoodWeekChart> {
  static const _letters = ['L', 'M', 'X', 'J', 'V', 'S', 'D'];
  static const double _height = 190;
  static const double _marker = 28;

  /// Día tocado; si no, el último con registro.
  int? _selected;

  @override
  Widget build(BuildContext context) {
    final values = widget.averages;
    final recorded = [
      for (var i = 0; i < 7; i++)
        if (values[i] != null) i,
    ];
    final selected = recorded.contains(_selected)
        ? _selected
        : (recorded.isEmpty ? null : recorded.last);

    return Column(
      children: [
        SizedBox(
          height: _height,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth;
              final step = (width - _marker) / 6;
              Offset position(int day, double value) => Offset(
                    _marker / 2 + day * step,
                    // Deja arriba sitio para la etiqueta.
                    52 + (1 - value / 4) * (_height - 52 - _marker),
                  );

              return Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned.fill(
                    child: CustomPaint(
                      painter: _ChartPainter(
                        guides: [
                          for (var i = 0; i < 7; i++) _marker / 2 + i * step,
                        ],
                        points: [
                          for (final i in recorded) position(i, values[i]!),
                        ],
                      ),
                    ),
                  ),
                  if (recorded.isEmpty)
                    Center(
                      child: Text(
                        'Aún no hay registros esta semana',
                        textAlign: TextAlign.center,
                        style: GoogleFonts.inter(
                            fontSize: 13, color: CalmColors.textSecondary),
                      ),
                    ),
                  for (final i in recorded)
                    _point(i, values[i]!, position(i, values[i]!),
                        i == selected),
                  if (selected != null)
                    _label(values[selected]!,
                        position(selected, values[selected]!), width),
                ],
              );
            },
          ),
        ),
        const SizedBox(height: 6),
        LayoutBuilder(
          builder: (context, constraints) {
            final step = (constraints.maxWidth - _marker) / 6;
            return SizedBox(
              height: 18,
              child: Stack(
                children: [
                  for (var i = 0; i < 7; i++)
                    Positioned(
                      left: i * step,
                      width: _marker,
                      child: Text(
                        _letters[i],
                        textAlign: TextAlign.center,
                        textScaler: TextScaler.noScaling,
                        style: GoogleFonts.inter(
                            fontSize: 13, color: CalmColors.textFaint),
                      ),
                    ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _point(int day, double value, Offset at, bool selected) {
    final mood = value.round().clamp(0, 4);

    return Positioned(
      left: at.dx - _marker / 2,
      top: at.dy - _marker / 2,
      child: Semantics(
        button: true,
        selected: selected,
        label: '${_letters[day]}: ${MoodData.moods[mood].label}',
        child: GestureDetector(
          onTap: () => setState(() => _selected = day),
          child: Container(
            width: _marker,
            height: _marker,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              border: Border.all(color: moodFaces[mood].accent, width: 1.6),
            ),
            child: MoodFaceIcon(
              mood,
              size: _marker - 4,
              style: selected
                  ? MoodFaceStyle.filled
                  : MoodFaceStyle.onWhite,
            ),
          ),
        ),
      ),
    );
  }

  Widget _label(double value, Offset at, double width) {
    final mood = value.round().clamp(0, 4);
    const boxWidth = 78.0;

    return Positioned(
      left: (at.dx - boxWidth / 2).clamp(0.0, math.max(0.0, width - boxWidth)),
      top: at.dy - _marker / 2 - 34,
      width: boxWidth,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 5),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: moodFaces[mood].background,
          borderRadius: BorderRadius.circular(9),
        ),
        child: Text(
          MoodData.moods[mood].label,
          maxLines: 1,
          textScaler: TextScaler.noScaling,
          style: GoogleFonts.inter(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: CalmColors.text,
          ),
        ),
      ),
    );
  }
}

class _ChartPainter extends CustomPainter {
  const _ChartPainter({required this.guides, required this.points});

  /// Posición horizontal de cada día.
  final List<double> guides;
  final List<Offset> points;

  @override
  void paint(Canvas canvas, Size size) {
    final dash = Paint()
      ..color = const Color(0xFFCBD6E8)
      ..strokeWidth = 1;
    for (final x in guides) {
      for (var y = 6.0; y < size.height; y += 14) {
        canvas.drawLine(Offset(x, y), Offset(x, y + 6), dash);
      }
    }
    if (points.length < 2) return;

    final line = Path()..moveTo(points.first.dx, points.first.dy);
    for (var i = 1; i < points.length; i++) {
      final a = points[i - 1];
      final b = points[i];
      final middle = (a.dx + b.dx) / 2;
      line.cubicTo(middle, a.dy, middle, b.dy, b.dx, b.dy);
    }
    final area = Path.from(line)
      ..lineTo(points.last.dx, size.height)
      ..lineTo(points.first.dx, size.height)
      ..close();

    canvas
      ..drawPath(
        area,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0x261F5FE0), Color(0x001F5FE0)],
          ).createShader(Offset.zero & size),
      )
      ..drawPath(
        line,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.4
          ..strokeCap = StrokeCap.round
          ..shader = const LinearGradient(
            colors: [Color(0xFF8A97AB), CalmColors.primary],
          ).createShader(Offset.zero & size),
      );
  }

  @override
  bool shouldRepaint(_ChartPainter oldDelegate) => true;
}
