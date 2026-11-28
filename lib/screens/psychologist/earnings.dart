// Ingresos estimados del psicólogo: sesiones realizadas por el precio que se
// guardó al agendarlas. La app no registra pagos.
import '../../utils/money.dart';
import '../../utils/spanish_dates.dart';
import 'psych_data.dart';

class MonthEarnings {
  const MonthEarnings({
    required this.month,
    required this.sessions,
    required this.upcoming,
  });

  /// Primer día del mes.
  final DateTime month;

  /// Sesiones realizadas del mes, de la más reciente a la más antigua.
  final List<Visit> sessions;

  /// Citas del mes que aún no terminan.
  final List<Visit> upcoming;

  factory MonthEarnings.of(List<Visit> visits, DateTime month, DateTime now) {
    final inMonth = [
      for (final v in visits)
        if (v.start.year == month.year && v.start.month == month.month) v,
    ];
    return MonthEarnings(
      month: DateTime(month.year, month.month),
      sessions: [
        for (final v in inMonth.reversed)
          if (v.isDone(now) && !v.noShow) v,
      ],
      upcoming: [for (final v in inMonth) if (!v.isDone(now)) v],
    );
  }

  static num _sum(Iterable<Visit> visits) =>
      visits.fold<num>(0, (total, v) => total + (v.price ?? 0));

  num get total => _sum(sessions);

  /// Lo que sumarían las citas pendientes.
  num get expected => _sum(upcoming);

  /// Sesiones realizadas sin precio guardado: no se suman.
  int get unpriced => sessions.where((v) => v.price == null).length;

  int get priced => sessions.length - unpriced;

  num get average => priced == 0 ? 0 : total / priced;

  /// Cuánto aportó cada paciente: (nombre, sesiones, total), de más a menos.
  List<(String, int, num)> get byPatient {
    final groups = <String, List<Visit>>{};
    for (final v in sessions) {
      (groups[v.patientId] ??= []).add(v);
    }
    return [
      for (final group in groups.values)
        (group.first.patientName, group.length, _sum(group)),
    ]..sort((a, b) => b.$3.compareTo(a.$3));
  }

  String get title => '${monthNames[month.month - 1]} ${month.year}';

  /// Texto para copiar y compartir.
  String summary() => [
        'Resumen de $title (ingreso estimado)',
        'Total: ${formatCop(total)}',
        'Sesiones realizadas: ${sessions.length}',
        if (unpriced > 0) 'Sin precio registrado (no sumadas): $unpriced',
        '',
        for (final (name, count, amount) in byPatient)
          '$name: ${count == 1 ? '1 sesión' : '$count sesiones'} · '
              '${formatCop(amount)}',
      ].join('\n');
}
