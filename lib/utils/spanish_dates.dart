/// Fechas y horas en español, como las muestra el diseño.
library;

const List<String> longWeekdays = [
  'Lunes', 'Martes', 'Miércoles', 'Jueves', 'Viernes', 'Sábado', 'Domingo', //
];

const List<String> shortWeekdays = [
  'Lun', 'Mar', 'Mié', 'Jue', 'Vie', 'Sáb', 'Dom', //
];

const List<String> shortMonths = [
  'Ene', 'Feb', 'Mar', 'Abr', 'May', 'Jun', //
  'Jul', 'Ago', 'Sep', 'Oct', 'Nov', 'Dic',
];

const List<String> monthNames = [
  'Enero', 'Febrero', 'Marzo', 'Abril', 'Mayo', 'Junio', //
  'Julio', 'Agosto', 'Septiembre', 'Octubre', 'Noviembre', 'Diciembre',
];

String _clock(DateTime t) {
  final hour = t.hour % 12 == 0 ? 12 : t.hour % 12;
  return '$hour:${t.minute.toString().padLeft(2, '0')}';
}

String _period(DateTime t) => t.hour < 12 ? 'a. m.' : 'p. m.';

/// "10:00 a. m."
String time12(DateTime t) => '${_clock(t)} ${_period(t)}';

/// "10:00 – 10:50 a. m.", repitiendo el periodo solo si cambia.
String timeRange12(DateTime start, DateTime end) =>
    _period(start) == _period(end)
        ? '${_clock(start)} – ${time12(end)}'
        : '${time12(start)} – ${time12(end)}';

/// Días naturales entre [date] y [now].
int _daysAgo(DateTime date, DateTime now) => DateTime.utc(
      now.year,
      now.month,
      now.day,
    ).difference(DateTime.utc(date.year, date.month, date.day)).inDays;

/// "12 nov", con el año si no es el actual.
String _shortDate(DateTime date, DateTime now) =>
    '${date.day} ${shortMonths[date.month - 1].toLowerCase()}'
    '${date.year == now.year ? '' : ' ${date.year}'}';

/// Momento del último mensaje en la lista: "10:24", "Ayer", "Lun" o "12 nov".
String conversationTime(DateTime date, DateTime now) {
  final days = _daysAgo(date, now);
  if (days <= 0) {
    return '${date.hour}:${date.minute.toString().padLeft(2, '0')}';
  }
  if (days == 1) return 'Ayer';
  if (days < 7) return shortWeekdays[date.weekday - 1];
  return _shortDate(date, now);
}

/// Separador de días del chat: "Hoy", "Ayer" o "12 nov".
String chatDay(DateTime date, DateTime now) {
  final days = _daysAgo(date, now);
  if (days <= 0) return 'Hoy';
  if (days == 1) return 'Ayer';
  return _shortDate(date, now);
}

/// Fecha y hora de una cita guardada como `date` y `startTime`/`endTime`.
DateTime? appointmentTime(Map<String, dynamic> data, [String key = 'startTime']) =>
    DateTime.tryParse('${data['date'] ?? ''} ${data[key] ?? ''}:00');
