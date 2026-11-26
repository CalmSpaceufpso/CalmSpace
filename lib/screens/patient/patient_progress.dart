// "Tu semana" y "Racha", calculadas con los registros de ánimo guardados.
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../auth/widgets/auth_widgets.dart';
import '../mood/mood_history_screen.dart';
import 'patient_card.dart';
import '../../theme/calm_theme.dart';

/// Días hacia atrás que se consultan; la racha no puede contar más.
const int _historyDays = 90;

class MoodProgress {
  const MoodProgress({
    required this.week,
    required this.todayIndex,
    required this.streak,
    required this.recentAverages,
  });

  /// De lunes a domingo: si hay algún registro ese día.
  final List<bool> week;

  /// Posición de hoy en [week].
  final int todayIndex;

  /// Días seguidos con registro hasta hoy, o hasta ayer si hoy aún no hay.
  final int streak;

  /// Ánimo promedio (0 a 4) de los últimos 7 días; nulo sin registros.
  final List<double?> recentAverages;

  factory MoodProgress.from(
    Map<String, List<MoodEntry>> days,
    DateTime now,
  ) {
    DateTime daysAgo(int n) => DateTime(now.year, now.month, now.day - n);
    List<MoodEntry> entries(DateTime d) => days[MoodData.keyFor(d)] ?? [];

    final todayIndex = now.weekday - 1;
    final week = [
      for (var i = 0; i < 7; i++) entries(daysAgo(todayIndex - i)).isNotEmpty,
    ];

    var streak = 0;
    var back = entries(daysAgo(0)).isEmpty ? 1 : 0;
    while (back <= _historyDays && entries(daysAgo(back)).isNotEmpty) {
      streak++;
      back++;
    }

    double? average(List<MoodEntry> list) => list.isEmpty
        ? null
        : list.fold<int>(0, (sum, e) => sum + e.value) / list.length;

    return MoodProgress(
      week: week,
      todayIndex: todayIndex,
      streak: streak,
      recentAverages: [
        for (var n = 6; n >= 0; n--) average(entries(daysAgo(n))),
      ],
    );
  }
}

class WeekAndStreakCards extends StatefulWidget {
  const WeekAndStreakCards({super.key, required this.refreshToken});

  /// Al cambiar se vuelven a consultar los registros.
  final int refreshToken;

  @override
  State<WeekAndStreakCards> createState() => _WeekAndStreakCardsState();
}

class _WeekAndStreakCardsState extends State<WeekAndStreakCards> {
  MoodProgress? _progress;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(WeekAndStreakCards oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.refreshToken != widget.refreshToken) _load();
  }

  Future<void> _load() async {
    try {
      final days = await MoodData.loadRangeOptimized(_historyDays);
      if (mounted) {
        setState(() => _progress = MoodProgress.from(days, DateTime.now()));
      }
    } catch (_) {
      // Sin datos las tarjetas quedan en su estado vacío.
    }
  }

  @override
  Widget build(BuildContext context) {
    final loading = _progress == null;
    final progress =
        _progress ?? MoodProgress.from(const {}, DateTime.now());

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: _WeekCard(progress: progress, loading: loading)),
          const SizedBox(width: patientGap),
          Expanded(child: _StreakCard(progress: progress, loading: loading)),
        ],
      ),
    );
  }
}

class _CardTitle extends StatelessWidget {
  const _CardTitle({required this.icon, required this.title});

  final String icon;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        PatientIconBox(icon: icon),
        const SizedBox(width: 8),
        Expanded(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(title, style: patientTitle()),
          ),
        ),
      ],
    );
  }
}

class _WeekCard extends StatelessWidget {
  const _WeekCard({required this.progress, required this.loading});

  final MoodProgress progress;
  final bool loading;

  static const _letters = ['L', 'M', 'X', 'J', 'V', 'S', 'D'];

  @override
  Widget build(BuildContext context) {
    final count = progress.week.where((done) => done).length;

    return PatientCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _CardTitle(
              icon: 'agenda', title: 'Tu semana'),
          const SizedBox(height: 8),
          Row(
            children: [
              SizedBox.square(
                dimension: 58,
                child: CustomPaint(
                  painter: _RingPainter(count / 7),
                  child: Center(
                    child: Text('$count/7',
                        textScaler: TextScaler.noScaling,
                        style: patientTitle(size: 20)),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                      !loading && count == 0
                          ? '¡Empieza\nhoy!'
                          : 'días\nregistrados',
                      style: patientSubtitle(size: 12)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              for (var i = 0; i < 7; i++)
                Expanded(
                  child: Semantics(
                    label: '${_letters[i]}: '
                        '${progress.week[i] ? 'registrado' : 'sin registro'}',
                    excludeSemantics: true,
                    child: Column(
                      children: [
                        Container(
                          width: 10,
                          height: 10,
                          decoration: BoxDecoration(
                            color: progress.week[i]
                                ? authBlue
                                : CalmColors.border,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _letters[i],
                          textScaler: TextScaler.noScaling,
                          style: GoogleFonts.inter(
                            fontSize: 10.5,
                            fontWeight: i == progress.todayIndex
                                ? FontWeight.w800
                                : FontWeight.w500,
                            color: i == progress.todayIndex
                                ? authDark
                                : patientMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StreakCard extends StatelessWidget {
  const _StreakCard({required this.progress, required this.loading});

  final MoodProgress progress;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final streak = progress.streak;
    final amount = streak >= _historyDays ? '$_historyDays+' : '$streak';
    final recorded = progress.recentAverages.whereType<double>().length;
    final hasChart = recorded >= 2;
    // Mensaje mientras no hay dos días con registro para dibujar la línea.
    final encouragement = loading
        ? ''
        : recorded == 0
            ? 'Cada registro cuenta'
            : '¡Buen paso! Sigue registrando';

    return PatientCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _CardTitle(icon: 'hoja', title: 'Racha'),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text('$amount ${streak == 1 ? 'día' : 'días'}',
                style: patientTitle(size: 28)
                    .copyWith(fontWeight: FontWeight.w700)),
          ),
          Text(streak == 0 ? 'Hoy puedes empezar' : 'Sigue así',
              style: patientSubtitle(size: 12.5)),
          const Spacer(),
          const SizedBox(height: 8),
          SizedBox(
            height: 36,
            child: hasChart
                ? Semantics(
                    label: 'Ánimo promedio de los últimos 7 días',
                    child: CustomPaint(
                      painter: _TrendPainter(progress.recentAverages),
                    ),
                  )
                : Center(
                    child: Text(
                      encouragement,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      style: GoogleFonts.inter(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: authBlue),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  const _RingPainter(this.fraction);

  final double fraction;

  @override
  void paint(Canvas canvas, Size size) {
    const width = 6.5;
    final rect = (Offset.zero & size).deflate(width / 2);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..color = CalmColors.border;

    canvas.drawOval(rect, paint);
    if (fraction <= 0) return;

    paint
      ..strokeCap = StrokeCap.round
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [CalmColors.aqua, CalmColors.primary],
      ).createShader(rect);
    canvas.drawArc(
        rect, -math.pi / 2, 2 * math.pi * fraction, false, paint);
  }

  @override
  bool shouldRepaint(_RingPainter oldDelegate) =>
      oldDelegate.fraction != fraction;
}

/// Línea con el ánimo promedio de cada día que tiene registros.
class _TrendPainter extends CustomPainter {
  const _TrendPainter(this.values);

  final List<double?> values;

  @override
  void paint(Canvas canvas, Size size) {
    const radius = 3.5;
    final points = [
      for (var i = 0; i < values.length; i++)
        if (values[i] case final value?)
          Offset(
            i / (values.length - 1) * (size.width - radius),
            radius + (1 - value / 4) * (size.height - 2 * radius),
          ),
    ];
    if (points.length < 2) return;

    final line = Path()..moveTo(points.first.dx, points.first.dy);
    for (final point in points.skip(1)) {
      line.lineTo(point.dx, point.dy);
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
            colors: [Color(0x331F5FE0), Color(0x001F5FE0)],
          ).createShader(Offset.zero & size),
      )
      ..drawPath(
        line,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..shader = const LinearGradient(
            colors: [CalmColors.aqua, CalmColors.primary],
          ).createShader(Offset.zero & size),
      )
      ..drawCircle(points.last, radius, Paint()..color = authBlue);
  }

  @override
  bool shouldRepaint(_TrendPainter oldDelegate) =>
      oldDelegate.values != values;
}
