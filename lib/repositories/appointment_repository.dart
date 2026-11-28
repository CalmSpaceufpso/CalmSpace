import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/appointment_model.dart';
import '../screens/availability/availability_plan.dart';

class AppointmentRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Future<List<ScheduleSlot>> getPsychologistSlots(String psychologistId) async {
    final doc = await _firestore
        .collection('psychologists')
        .doc(psychologistId)
        .collection('settings')
        .doc('availability')
        .get();
        
    if (!doc.exists) return [];
    
    final data = doc.data();
    if (data == null || data['slots'] == null) return [];
    
    final slotsList = data['slots'] as List;
    return slotsList.map((s) => ScheduleSlot(
      id: s['id'] ?? '',
      day: s['day'] ?? '',
      startTime: s['startTime'] ?? '',
      endTime: s['endTime'] ?? '',
    )).toList();
  }

  /// Turnos de [date] que ya tienen cita: los de su mismo ID y los de
  /// [slots] que se cruzan en horario (al cambiar la duración cambian los IDs).
  Future<Set<String>> getOccupiedSlots(
    String psychologistId,
    String date, [
    List<ScheduleSlot> slots = const [],
  ]) async {
    final query = await _firestore
        .collection('appointments')
        .where('psychologistId', isEqualTo: psychologistId)
        .where('date', isEqualTo: date)
        .where('status', whereIn: ['scheduled', 'confirmed'])
        .get();

    final occupied = <String>{};
    for (final doc in query.docs) {
      final data = doc.data();
      final slotId = data['slotId'];
      if (slotId is String) occupied.add(slotId);
      final start = minutesOf(data['startTime']);
      final end = minutesOf(data['endTime']);
      if (start == null || end == null) continue;
      final booked = TimeRange(start, end);
      for (final slot in slots) {
        final from = minutesOf(slot.startTime), to = minutesOf(slot.endTime);
        if (from != null &&
            to != null &&
            booked.overlaps(TimeRange(from, to))) {
          occupied.add(slot.id);
        }
      }
    }
    return occupied;
  }

  Future<void> createAppointment(AppointmentModel appointment) async {
    await _firestore.collection('appointments').add(appointment.toMap());
  }
}
