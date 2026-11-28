// Horario semanal del psicólogo: franjas, duración y descanso, y los turnos que
// salen de ellos. Los turnos se guardan en `slots` con el formato de siempre,
// que es el que usa el paciente para agendar.

/// Días como se guardan en `slots` (sin tildes), de lunes a domingo.
const List<String> availabilityDays = [
  'Lunes', 'Martes', 'Miercoles', 'Jueves', 'Viernes', 'Sabado', 'Domingo', //
];

const List<int> sessionOptions = [45, 50, 60];

class ScheduleSlot {
  const ScheduleSlot({
    required this.id,
    required this.day,
    required this.startTime,
    required this.endTime,
  });

  final String id;
  final String day;
  final String startTime;
  final String endTime;

  String get label => '$startTime - $endTime';

  Map<String, dynamic> toMap() {
    return {'id': id, 'day': day, 'startTime': startTime, 'endTime': endTime};
  }
}

/// Franja de un día, en minutos desde medianoche.
class TimeRange {
  const TimeRange(this.start, this.end);

  final int start;
  final int end;

  bool overlaps(TimeRange other) => start < other.end && other.start < end;

  String get label => '${clockOf(start)} – ${clockOf(end)}';
}

/// 570 → "09:30".
String clockOf(int minutes) =>
    '${(minutes ~/ 60).toString().padLeft(2, '0')}:'
    '${(minutes % 60).toString().padLeft(2, '0')}';

/// "09:30" → 570; nulo si no es una hora.
int? minutesOf(Object? clock) {
  final parts = '$clock'.split(':');
  if (parts.length != 2) return null;
  final hour = int.tryParse(parts[0]), minute = int.tryParse(parts[1]);
  if (hour == null || minute == null) return null;
  return hour * 60 + minute;
}

class WeekPlan {
  WeekPlan({
    Map<String, List<TimeRange>>? ranges,
    this.sessionMinutes = 50,
    this.breakMinutes = 10,
  }) : ranges = ranges ?? {};

  /// Franjas por día, ordenadas.
  final Map<String, List<TimeRange>> ranges;
  int sessionMinutes;
  int breakMinutes;

  /// Lee el documento de disponibilidad. Los guardados antes de las franjas solo
  /// tienen turnos de una hora: se unen los seguidos y se mantienen 60 minutos
  /// sin descanso, así al guardar salen los mismos turnos.
  factory WeekPlan.fromData(Map<String, dynamic>? data) {
    if (data == null) return WeekPlan();

    final saved = data['ranges'];
    final source = saved is List ? saved : data['slots'];
    final ranges = <String, List<TimeRange>>{};
    if (source is List) {
      for (final item in source.whereType<Map>()) {
        final start = minutesOf(item['startTime']);
        final end = minutesOf(item['endTime']);
        final day = item['day'];
        if (day is String && start != null && end != null && end > start) {
          (ranges[day] ??= []).add(TimeRange(start, end));
        }
      }
    }
    for (final day in ranges.keys.toList()) {
      ranges[day]!.sort((a, b) => a.start.compareTo(b.start));
      if (saved is! List) ranges[day] = _joined(ranges[day]!);
    }

    return WeekPlan(
      ranges: ranges,
      sessionMinutes:
          (data['sessionMinutes'] as num?)?.toInt() ??
              (saved is List ? 50 : 60),
      breakMinutes:
          (data['breakMinutes'] as num?)?.toInt() ?? (saved is List ? 10 : 0),
    );
  }

  static List<TimeRange> _joined(List<TimeRange> sorted) {
    final result = <TimeRange>[];
    for (final range in sorted) {
      if (result.isNotEmpty && range.start <= result.last.end) {
        final last = result.removeLast();
        result.add(TimeRange(
          last.start,
          range.end > last.end ? range.end : last.end,
        ));
      } else {
        result.add(range);
      }
    }
    return result;
  }

  /// Turnos que caben en cada franja.
  List<ScheduleSlot> slots() => [
        for (final day in availabilityDays)
          for (final range in ranges[day] ?? const <TimeRange>[])
            for (var start = range.start;
                start + sessionMinutes <= range.end;
                start += sessionMinutes + breakMinutes)
              ScheduleSlot(
                id: '${day.toLowerCase()}-${clockOf(start)}',
                day: day,
                startTime: clockOf(start),
                endTime: clockOf(start + sessionMinutes),
              ),
      ];

  List<Map<String, dynamic>> rangeMaps() => [
        for (final day in availabilityDays)
          for (final range in ranges[day] ?? const <TimeRange>[])
            {
              'day': day,
              'startTime': clockOf(range.start),
              'endTime': clockOf(range.end),
            },
      ];
}
