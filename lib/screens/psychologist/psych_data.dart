// Datos que comparten las pantallas del psicólogo. Todo se calcula a partir de
// las citas agendadas y de los registros de ánimo; no hay campos nuevos.
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../utils/spanish_dates.dart';
import '../mood/mood_history_screen.dart';

/// Días que se miran para el ánimo y para considerar nuevo a un paciente.
const int moodDays = 7;
const int newPatientDays = 30;

/// Una cita vista desde el psicólogo.
class Visit {
  const Visit({
    required this.id,
    required this.data,
    required this.start,
    required this.end,
    required this.isFirst,
  });

  final String id;
  final Map<String, dynamic> data;
  final DateTime start;
  final DateTime? end;

  /// No hay una cita anterior con este paciente.
  final bool isFirst;

  String get patientId => data['patientId'] as String? ?? '';

  String get patientName {
    final name = data['patientName'] as String? ?? '';
    return name.isEmpty ? 'Paciente' : name;
  }

  /// Igual que en las agendas: pasada una hora del inicio cuenta como pasada.
  bool isPast(DateTime now) =>
      start.isBefore(now.subtract(const Duration(hours: 1)));

  /// El psicólogo marcó que el paciente no asistió.
  bool get noShow => data['attendance'] == 'no_show';

  /// Valor guardado al agendar.
  num? get price => data['price'] as num?;

  /// Ya terminó; sin hora de fin se cuenta una hora.
  bool isDone(DateTime now) =>
      !(end ?? start.add(const Duration(hours: 1))).isAfter(now);

  int? get minutes {
    final finish = end;
    if (finish == null || !finish.isAfter(start)) return null;
    return finish.difference(start).inMinutes;
  }

  /// "Primera sesión · 50 min" o "Seguimiento · 50 min".
  String get summary => [
        isFirst ? 'Primera sesión' : 'Seguimiento',
        if (minutes != null) '$minutes min',
      ].join(' · ');
}

/// Citas agendadas del psicólogo, de la más antigua a la más lejana.
Stream<List<Visit>> psychologistVisits(String uid) => FirebaseFirestore
    .instance
    .collection('appointments')
    .where('psychologistId', isEqualTo: uid)
    .where('status', isEqualTo: 'scheduled')
    .snapshots()
    .map((snapshot) {
      final dated = [
        for (final doc in snapshot.docs)
          if (appointmentTime(doc.data()) != null)
            (doc.id, doc.data(), appointmentTime(doc.data())!),
      ]..sort((a, b) => a.$3.compareTo(b.$3));

      final seen = <String>{};
      return [
        for (final (id, data, start) in dated)
          Visit(
            id: id,
            data: data,
            start: start,
            end: appointmentTime(data, 'endTime'),
            isFirst: seen.add('${data['patientId']}'),
          ),
      ];
    });

/// Un paciente y sus citas con este psicólogo.
class Patient {
  const Patient({required this.id, required this.name, required this.visits});

  final String id;
  final String name;

  /// De la más antigua a la más lejana.
  final List<Visit> visits;

  Visit? nextVisit(DateTime now) {
    for (final visit in visits) {
      if (!visit.isPast(now)) return visit;
    }
    return null;
  }

  /// Su primera cita es de los últimos [newPatientDays] días o aún no llega.
  bool isNew(DateTime now) => visits.first.start
      .isAfter(now.subtract(const Duration(days: newPatientDays)));
}

/// Pacientes con alguna cita agendada, por nombre.
List<Patient> patientsFrom(List<Visit> visits) {
  final groups = <String, List<Visit>>{};
  for (final visit in visits) {
    if (visit.patientId.isNotEmpty) {
      (groups[visit.patientId] ??= []).add(visit);
    }
  }
  return [
    for (final group in groups.entries)
      Patient(
        id: group.key,
        name: group.value.last.patientName,
        visits: group.value,
      ),
  ]..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
}

/// Ánimo de los últimos [moodDays] días.
class MoodSummary {
  const MoodSummary({this.last, this.isLow = false});

  /// Último estado registrado (0 a 4); nulo sin registros.
  final int? last;

  /// El promedio queda en "Mal" o peor.
  final bool isLow;

  factory MoodSummary.from(
    Map<String, List<MoodEntry>> days,
    DateTime now,
  ) {
    final from = MoodData.keyFor(
        DateTime(now.year, now.month, now.day - (moodDays - 1)));
    final keys = [
      for (final key in days.keys)
        if (key.compareTo(from) >= 0) key,
    ]..sort();

    int minute(MoodEntry e) => e.hour * 60 + e.minute;
    final entries = [
      for (final key in keys)
        ...([...days[key]!]..sort((a, b) => minute(a).compareTo(minute(b)))),
    ];
    if (entries.isEmpty) return const MoodSummary();

    final average = entries.fold<int>(0, (total, e) => total + e.value) /
        entries.length;
    // Por debajo de 1,5 redondea a "Mal" (1) o "Muy mal" (0).
    return MoodSummary(last: entries.last.value, isLow: average < 1.5);
  }

  static Future<MoodSummary> load(String patientId) async {
    final days = await MoodData.loadRangeOptimized(
      moodDays - 1,
      patientId: patientId,
    );
    return MoodSummary.from(days, DateTime.now());
  }
}
