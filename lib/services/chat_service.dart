// Mensajería con la estructura de la rama HU-12:
// appointments/{cita}/messages/{mensaje}, y en la cita `lastMessage` y
// `lastMessageAt`. Solo se puede escribir a quien se tiene una cita agendada.
//
// Además, en la cita se guardan por usuario `unread.{uid}` (mensajes sin leer)
// y `readAt.{uid}` (hasta cuándo ha leído).
import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../utils/spanish_dates.dart';

class ChatMessage {
  const ChatMessage({
    required this.senderId,
    required this.text,
    required this.sentAt,
    required this.isPending,
    required this.roomId,
    required this.isRead,
  });

  final String senderId;
  final String text;
  final DateTime sentAt;

  /// Escrito en este dispositivo y aún sin confirmar por el servidor.
  final bool isPending;

  /// Cita donde está guardado.
  final String roomId;

  /// La otra persona abrió el chat después de que se envió.
  final bool isRead;
}

/// Una conversación con una persona; reúne las citas que se tienen con ella.
class Conversation {
  const Conversation({
    required this.contactId,
    required this.contactName,
    required this.ownName,
    required this.appointmentIds,
    required this.roomId,
    this.lastMessage,
    this.lastMessageAt,
    this.nextSession,
    this.unread = 0,
  });

  final String contactId;
  final String contactName;

  /// Nombre propio, tal como figura en la cita.
  final String ownName;
  final List<String> appointmentIds;

  /// Cita donde se guardan los mensajes nuevos.
  final String roomId;
  final String? lastMessage;
  final DateTime? lastMessageAt;

  /// Datos de la próxima cita, para la videollamada.
  final Map<String, dynamic>? nextSession;

  /// Mensajes recibidos que aún no se han leído.
  final int unread;

  bool get hasMessages => lastMessage != null;
}

abstract final class ChatService {
  static final _db = FirebaseFirestore.instance;

  static CollectionReference<Map<String, dynamic>> get _appointments =>
      _db.collection('appointments');

  /// Conversaciones posibles: una por persona con cita agendada, primero las
  /// de mensajes más recientes.
  static Stream<List<Conversation>> conversations({
    required String uid,
    required bool isPsychologist,
  }) {
    final ownKey = isPsychologist ? 'psychologist' : 'patient';
    final contactKey = isPsychologist ? 'patient' : 'psychologist';
    final fallback = isPsychologist ? 'Paciente' : 'Psicólogo';

    // Se incluyen las canceladas para conservar sus mensajes.
    return _appointments
        .where('${ownKey}Id', isEqualTo: uid)
        .snapshots()
        .map((snapshot) {
      final groups =
          <String, List<QueryDocumentSnapshot<Map<String, dynamic>>>>{};
      for (final doc in snapshot.docs) {
        final id = doc.data()['${contactKey}Id'] as String? ?? '';
        if (id.isNotEmpty) (groups[id] ??= []).add(doc);
      }

      // Hace falta una cita agendada, o mensajes ya intercambiados.
      groups.removeWhere((_, docs) => !docs.any((doc) =>
          doc.data()['status'] == 'scheduled' ||
          doc.data()['lastMessage'] != null));

      final list = [
        for (final group in groups.entries)
          _conversation(
              uid, group.key, group.value, ownKey, contactKey, fallback),
      ];
      list.sort((a, b) {
        final first = a.lastMessageAt, second = b.lastMessageAt;
        if (first != null && second != null) return second.compareTo(first);
        if (first != null) return -1;
        if (second != null) return 1;
        return a.contactName.compareTo(b.contactName);
      });
      return list;
    });
  }

  /// Cuántas conversaciones tienen algo sin leer, para la barra inferior.
  static Stream<int> unreadConversations({
    required String uid,
    required bool isPsychologist,
  }) =>
      conversations(uid: uid, isPsychologist: isPsychologist)
          .map((list) => list.where((c) => c.unread > 0).length);

  static Conversation _conversation(
    String uid,
    String contactId,
    List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
    String ownKey,
    String contactKey,
    String fallback,
  ) {
    // Mientras el servidor no pone la hora, un mensaje recién enviado cuenta
    // como de ahora.
    DateTime? messageAt(Map<String, dynamic> data) {
      if (data['lastMessage'] == null) return null;
      return (data['lastMessageAt'] as Timestamp?)?.toDate() ?? DateTime.now();
    }

    DateTime startOf(Map<String, dynamic> data) =>
        appointmentTime(data) ?? DateTime(1970);

    // La sala es la cita con el mensaje más reciente; sin mensajes, la cita
    // más nueva.
    var room = docs.first;
    for (final doc in docs.skip(1)) {
      final current = messageAt(room.data());
      final other = messageAt(doc.data());
      final newer = other != null
          ? current == null || other.isAfter(current)
          : current == null &&
              startOf(doc.data()).isAfter(startOf(room.data()));
      if (newer) room = doc;
    }

    final limit = DateTime.now().subtract(const Duration(hours: 1));
    final upcoming = [
      for (final doc in docs)
        if (doc.data()['status'] == 'scheduled' &&
            startOf(doc.data()).isAfter(limit))
          doc.data(),
    ]..sort((a, b) => startOf(a).compareTo(startOf(b)));

    var unread = 0;
    for (final doc in docs) {
      final counts = doc.data()['unread'];
      final own = counts is Map ? counts[uid] : null;
      if (own is num) unread += own.toInt();
    }

    final data = room.data();
    return Conversation(
      contactId: contactId,
      contactName: data['${contactKey}Name'] as String? ?? fallback,
      ownName: data['${ownKey}Name'] as String? ?? '',
      appointmentIds: [for (final doc in docs) doc.id],
      roomId: room.id,
      lastMessage: data['lastMessage'] as String?,
      lastMessageAt: messageAt(data),
      nextSession: upcoming.isEmpty ? null : upcoming.first,
      unread: unread,
    );
  }

  /// Mensajes de todas las citas de la conversación, del más antiguo al más
  /// reciente, indicando cuáles ha leído [contactId].
  static Stream<List<ChatMessage>> messages(
    List<String> appointmentIds, {
    required String contactId,
  }) {
    final byRoom = <String, QuerySnapshot<Map<String, dynamic>>>{};
    final readByRoom = <String, DateTime>{};
    final subscriptions = <StreamSubscription<void>>[];
    late final StreamController<List<ChatMessage>> controller;

    void emit() {
      if (byRoom.length < appointmentIds.length) return;
      // Abrir el chat cuenta para todas sus citas: vale la lectura más nueva.
      DateTime? readAt;
      for (final date in readByRoom.values) {
        if (readAt == null || date.isAfter(readAt)) readAt = date;
      }

      ChatMessage message(
        String roomId,
        QueryDocumentSnapshot<Map<String, dynamic>> doc,
      ) {
        final data = doc.data();
        final sentAt =
            (data['sentAt'] as Timestamp?)?.toDate() ?? DateTime.now();
        final isPending = doc.metadata.hasPendingWrites;
        return ChatMessage(
          roomId: roomId,
          senderId: data['senderId'] as String? ?? '',
          text: data['text'] as String? ?? '',
          sentAt: sentAt,
          isPending: isPending,
          isRead: !isPending && readAt != null && !sentAt.isAfter(readAt),
        );
      }

      controller.add(
        [
          for (final room in byRoom.entries)
            for (final doc in room.value.docs) message(room.key, doc),
        ]..sort((a, b) => a.sentAt.compareTo(b.sentAt)),
      );
    }

    controller = StreamController<List<ChatMessage>>(
      onListen: () {
        for (final id in appointmentIds) {
          final room = _appointments.doc(id);
          subscriptions
            ..add(room
                .collection('messages')
                .snapshots(includeMetadataChanges: true)
                .listen(
              (snapshot) {
                byRoom[id] = snapshot;
                emit();
              },
              onError: controller.addError,
            ))
            ..add(room.snapshots().listen(
              (snapshot) {
                final reads = snapshot.data()?['readAt'];
                final date = reads is Map ? reads[contactId] : null;
                if (date is! Timestamp) return;
                readByRoom[id] = date.toDate();
                emit();
              },
              onError: controller.addError,
            ));
        }
      },
      onCancel: () => Future.wait([for (final s in subscriptions) s.cancel()]),
    );
    return controller.stream;
  }

  /// Guarda el mensaje, la vista previa de la conversación y suma uno a lo que
  /// [recipientId] tiene sin leer. Sin conexión el futuro no termina hasta
  /// reconectar.
  static Future<void> send({
    required String roomId,
    required String senderId,
    required String senderName,
    required String recipientId,
    required String text,
  }) {
    final room = _appointments.doc(roomId);
    final batch = _db.batch()
      ..set(room.collection('messages').doc(), {
        'senderId': senderId,
        'senderName': senderName,
        'text': text,
        'sentAt': FieldValue.serverTimestamp(),
      })
      ..update(room, {
        'lastMessage': text,
        'lastMessageAt': FieldValue.serverTimestamp(),
        'unread.$recipientId': FieldValue.increment(1),
      });
    return batch.commit();
  }

  /// [uid] ha leído lo recibido en esas citas.
  static Future<void> markRead({
    required Iterable<String> roomIds,
    required String uid,
  }) {
    final batch = _db.batch();
    for (final id in roomIds) {
      batch.update(_appointments.doc(id), {
        'unread.$uid': 0,
        'readAt.$uid': FieldValue.serverTimestamp(),
      });
    }
    return batch.commit();
  }

  /// Foto guardada en el documento de la persona; nula si no hay o no se
  /// puede leer.
  static Future<String?> photoOf(String uid) async {
    try {
      final doc = await _db.collection('users').doc(uid).get();
      return doc.data()?['photoUrl'] as String?;
    } catch (_) {
      return null;
    }
  }
}
