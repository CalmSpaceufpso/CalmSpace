// Cálculos de "Tu actividad". Todo sale de las citas que ya terminaron.
import 'psych_data.dart';

enum ActivityPeriod {
  week('Semana'),
  month('Mes'),
  year('Año');

  const ActivityPeriod(this.label);

  final String label;

  /// Primer día del periodo actual.
  DateTime start(DateTime now) => switch (this) {
        week => DateTime(now.year, now.month, now.day - (now.weekday - 1)),
        month => DateTime(now.year, now.month),
        year => DateTime(now.year),
      };

  DateTime previousStart(DateTime now) {
    final from = start(now);
    return switch (this) {
      week => DateTime(from.year, from.month, from.day - 7),
      month => DateTime(from.year, from.month - 1),
      year => DateTime(from.year - 1),
    };
  }
}

/// Resumen de las citas terminadas en un tramo.
class ActivityTotals {
  const ActivityTotals({
    required this.patients,
    required this.sessions,
    required this.minutes,
  });

  final int patients;
  final int sessions;
  final int minutes;

  double get hours => minutes / 60;

  factory ActivityTotals.of(Iterable<Visit> visits) => ActivityTotals(
        patients: {for (final v in visits) v.patientId}.length,
        sessions: visits.length,
        minutes: visits.fold(0, (sum, v) => sum + (v.minutes ?? 60)),
      );
}

class Activity {
  const Activity({
    required this.current,
    required this.previous,
    required this.bars,
  });

  final ActivityTotals current;

  /// El periodo anterior hasta el mismo punto, para comparar por igual.
  final ActivityTotals previous;

  /// Etiqueta y citas terminadas de cada tramo del periodo actual.
  final List<(String, int)> bars;

  factory Activity.from(
    List<Visit> visits,
    ActivityPeriod period,
    DateTime now,
  ) {
    // Las inasistencias no cuentan como sesiones.
    final done = [
      for (final v in visits)
        if (v.isDone(now) && !v.noShow) v,
    ];
    final from = period.start(now);
    final before = period.previousStart(now);
    var until = before.add(now.difference(from));
    if (until.isAfter(from)) until = from;

    Iterable<Visit> between(DateTime a, DateTime b) =>
        done.where((v) => !v.start.isBefore(a) && v.start.isBefore(b));

    final current = between(from, now).toList();

    int count(bool Function(Visit) test) => current.where(test).length;
    final bars = switch (period) {
      ActivityPeriod.week => [
          for (final (i, day) in const ['L', 'M', 'X', 'J', 'V', 'S', 'D']
              .indexed)
            (day, count((v) => v.start.weekday == i + 1)),
        ],
      // Semanas de siete días contadas desde el día 1.
      ActivityPeriod.month => [
          for (var i = 0;
              i * 7 < DateTime(now.year, now.month + 1, 0).day;
              i++)
            ('S${i + 1}', count((v) => (v.start.day - 1) ~/ 7 == i)),
        ],
      ActivityPeriod.year => [
          for (final (i, month) in const [
            'E', 'F', 'M', 'A', 'M', 'J', 'J', 'A', 'S', 'O', 'N', 'D', //
          ].indexed)
            (month, count((v) => v.start.month == i + 1)),
        ],
    };

    return Activity(
      current: ActivityTotals.of(current),
      previous: ActivityTotals.of(between(before, until)),
      bars: bars,
    );
  }
}
