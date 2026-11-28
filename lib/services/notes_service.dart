// Notas privadas de sesión. Viven bajo el psicólogo,
// `psychologists/{uid}/notes`, para que las reglas solo se las dejen leer a él.
import 'package:cloud_firestore/cloud_firestore.dart';

class SessionNote {
  const SessionNote({
    required this.id,
    required this.text,
    required this.createdAt,
    this.appointmentId,
  });

  final String id;
  final String text;
  final DateTime createdAt;

  /// Cita a la que se refiere; nulo en las notas generales.
  final String? appointmentId;
}

abstract final class NotesService {
  static CollectionReference<Map<String, dynamic>> _notes(String psychId) =>
      FirebaseFirestore.instance
          .collection('psychologists')
          .doc(psychId)
          .collection('notes');

  /// Notas sobre un paciente, de la más reciente a la más antigua.
  static Stream<List<SessionNote>> watch(String psychId, String patientId) =>
      _notes(psychId)
          .where('patientId', isEqualTo: patientId)
          .snapshots()
          .map((snapshot) {
        final list = [
          for (final doc in snapshot.docs)
            SessionNote(
              id: doc.id,
              text: '${doc.data()['text'] ?? ''}',
              appointmentId: doc.data()['appointmentId'] as String?,
              // Sin confirmar por el servidor cuenta como de ahora.
              createdAt:
                  (doc.data()['createdAt'] as Timestamp?)?.toDate() ??
                      DateTime.now(),
            ),
        ];
        // Se ordena aquí para no necesitar un índice compuesto.
        list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
        return list;
      });

  /// Crea la nota o, con [noteId], cambia su texto.
  static Future<void> save({
    required String psychId,
    required String patientId,
    required String text,
    String? noteId,
    String? appointmentId,
  }) {
    if (noteId != null) {
      return _notes(psychId).doc(noteId).update({
        'text': text,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }
    return _notes(psychId).doc().set({
      'patientId': patientId,
      'text': text,
      if (appointmentId != null) 'appointmentId': appointmentId,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  static Future<void> delete(String psychId, String noteId) =>
      _notes(psychId).doc(noteId).delete();
}
