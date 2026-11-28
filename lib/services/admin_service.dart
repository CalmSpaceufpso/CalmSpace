// Datos y acciones del administrador.
//
// Privacidad: solo se leen los campos de [AdminAccount]. El ánimo, los
// intereses, los mensajes y las notas de los pacientes no se consultan nunca.
import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/user_role.dart';

/// Estado de una cuenta (`status`). Sin valor cuenta como activa.
enum AccountStatus {
  active('activo', 'Activo'),
  pending('pendiente', 'Pendiente'),
  rejected('rechazado', 'Rechazado'),

  /// Lo usan otras ramas del equipo; aquí solo se muestra.
  banned('baneado', 'Baneado');

  const AccountStatus(this.value, this.label);

  final String value;
  final String label;

  static AccountStatus from(Object? value) {
    for (final status in values) {
      if (status.value == value) return status;
    }
    return active;
  }
}

/// Lo que el administrador puede ver de una cuenta.
class AdminAccount {
  const AdminAccount({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    required this.status,
    this.createdAt,
    this.photoUrl,
    this.specialty = '',
    this.license = '',
    this.experienceYears,
    this.description = '',
    this.areas = const [],
    this.rejectionReason = '',
    this.reviewedAt,
  });

  final String id;
  final String name;
  final String email;

  /// Nulo si la cuenta no tiene un rol válido.
  final UserRole? role;
  final AccountStatus status;
  final DateTime? createdAt;
  final String? photoUrl;

  // Datos profesionales del psicólogo.
  final String specialty;
  final String license;
  final int? experienceYears;
  final String description;
  final List<String> areas;
  final String rejectionReason;
  final DateTime? reviewedAt;

  bool get isPsychologist => role == UserRole.psychologist;

  String get roleLabel => switch (role) {
        UserRole.patient => 'Paciente',
        UserRole.psychologist => 'Psicólogo',
        UserRole.admin => 'Administrador',
        null => 'Sin rol',
      };

  /// Datos de la tarjeta profesional que faltan.
  List<String> get missing => [
        if (specialty.isEmpty) 'especialidad',
        if (license.isEmpty) 'cédula',
        if (description.isEmpty) 'descripción',
      ];

  factory AdminAccount.from(String id, Map<String, dynamic> data) {
    String text(String key) => '${data[key] ?? ''}'.trim();
    DateTime? date(String key) {
      final value = data[key];
      return value is Timestamp ? value.toDate() : null;
    }

    final areas = data['areas'];
    final name = text('name').isEmpty ? text('fullName') : text('name');

    return AdminAccount(
      id: id,
      name: name.isEmpty ? 'Sin nombre' : name,
      email: text('email'),
      role: UserRole.from(data['role']),
      status: AccountStatus.from(data['status']),
      createdAt: date('createdAt'),
      photoUrl: data['photoUrl'] as String?,
      specialty: text('specialty'),
      license: text('license'),
      experienceYears: (data['experienceYears'] as num?)?.toInt(),
      description: text('description'),
      areas: areas is List ? areas.whereType<String>().toList() : const [],
      rejectionReason: text('rejectionReason'),
      reviewedAt: date('reviewedAt'),
    );
  }
}

/// Una decisión registrada en `admin_logs`.
class AdminLog {
  const AdminLog({required this.action, required this.reason, this.at});

  final String action;
  final String reason;
  final DateTime? at;

  String get label => switch (action) {
        'approve_psychologist' => 'Aprobado',
        'reject_psychologist' => 'Rechazado',
        _ => action,
      };
}

abstract final class AdminService {
  static final _db = FirebaseFirestore.instance;

  /// Todas las cuentas, de la más reciente a la más antigua.
  static Stream<List<AdminAccount>> accounts() =>
      _db.collection('users').snapshots().map((snapshot) {
        final list = [
          for (final doc in snapshot.docs)
            AdminAccount.from(doc.id, doc.data()),
        ];
        // Las cuentas antiguas sin fecha van al final.
        final unknown = DateTime(1970);
        list.sort((a, b) =>
            (b.createdAt ?? unknown).compareTo(a.createdAt ?? unknown));
        return list;
      });

  /// Aprueba o rechaza a un psicólogo y deja constancia, todo a la vez.
  static Future<void> review({
    required String adminId,
    required String psychologistId,
    required bool approve,
    String reason = '',
  }) {
    assert(approve || reason.trim().isNotEmpty, 'El rechazo lleva motivo.');
    final batch = _db.batch()
      ..update(_db.collection('users').doc(psychologistId), {
        'status': (approve ? AccountStatus.active : AccountStatus.rejected)
            .value,
        'rejectionReason': approve ? FieldValue.delete() : reason.trim(),
        'reviewedAt': FieldValue.serverTimestamp(),
        'reviewedBy': adminId,
      })
      ..set(_db.collection('admin_logs').doc(), {
        'adminId': adminId,
        'targetUserId': psychologistId,
        'actionType':
            approve ? 'approve_psychologist' : 'reject_psychologist',
        if (!approve) 'reason': reason.trim(),
        'timestamp': FieldValue.serverTimestamp(),
      });
    return batch.commit();
  }

  /// Decisiones sobre una cuenta, de la más reciente a la más antigua.
  static Stream<List<AdminLog>> history(String userId) => _db
          .collection('admin_logs')
          .where('targetUserId', isEqualTo: userId)
          .snapshots()
          .map((snapshot) {
        final list = [
          for (final doc in snapshot.docs)
            AdminLog(
              action: '${doc.data()['actionType'] ?? ''}',
              reason: '${doc.data()['reason'] ?? ''}',
              at: (doc.data()['timestamp'] as Timestamp?)?.toDate(),
            ),
        ];
        final now = DateTime.now();
        list.sort((a, b) => (b.at ?? now).compareTo(a.at ?? now));
        return list;
      });
}
