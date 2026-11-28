import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../widgets/calm_dialog.dart';
import '../widgets/calm_icon.dart';

/// Pide confirmación y envía al correo de la cuenta el enlace para cambiar la
/// contraseña.
Future<void> sendPasswordReset(BuildContext context) async {
  final email = FirebaseAuth.instance.currentUser?.email;
  if (email == null) return;

  await showCalmDialog(
    context,
    icon: const CalmIcon('candado', size: 30),
    ask: CalmDialogText(
      'Cambiar contraseña',
      'Te enviaremos un enlace a $email',
      highlight: email,
    ),
    confirmLabel: 'Enviar enlace',
    loadingLabel: 'Enviando el enlace',
    onConfirm: () =>
        FirebaseAuth.instance.sendPasswordResetEmail(email: email),
    success: CalmDialogText(
      '¡Correo enviado!',
      'Revisa $email para cambiar tu contraseña.',
      highlight: email,
    ),
    failure: (error) => CalmDialogText(
      'No se pudo enviar',
      switch (error is FirebaseAuthException ? error.code : null) {
        'network-request-failed' => 'Sin conexión a internet.',
        'too-many-requests' => 'Demasiados intentos. Intenta más tarde.',
        _ => 'No se pudo enviar el correo. Inténtalo de nuevo.',
      },
    ),
  );
}
