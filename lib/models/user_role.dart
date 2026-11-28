/// Roles de `users/{uid}`. El campo `role` se compara tal cual: cualquier otro
/// valor, incluso con otras mayúsculas, se considera desconocido.
enum UserRole {
  patient('Paciente'),
  psychologist('Psicólogo'),

  /// Solo se asigna a mano en Firebase.
  admin('Admin');

  const UserRole(this.value);

  /// Texto guardado en Firestore.
  final String value;

  /// Nulo si [value] falta, está vacío o no es un rol conocido.
  static UserRole? from(Object? value) {
    for (final role in values) {
      if (role.value == value) return role;
    }
    return null;
  }
}
