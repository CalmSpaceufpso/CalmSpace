import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../theme/calm_theme.dart';
import '../widgets/calm_dialog.dart';

/// Pide confirmación antes de cerrar la sesión.
Future<void> confirmSignOut(BuildContext context) => showCalmDialog(
      context,
      // No hay un icono propio de salir.
      icon: const Icon(Icons.logout_rounded,
          size: 30, color: CalmColors.primary),
      ask: const CalmDialogText(
        'Cerrar sesión',
        '¿Seguro que quieres salir de tu cuenta?',
      ),
      confirmLabel: 'Cerrar sesión',
      loadingLabel: 'Cerrando sesión',
      onConfirm: () => FirebaseAuth.instance.signOut(),
      failure: (_) => const CalmDialogText(
        'No se pudo cerrar la sesión',
        'Inténtalo de nuevo.',
      ),
    );
