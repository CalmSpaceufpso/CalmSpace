// Pantallas que aparecen mientras se comprueba la cuenta o cuando no se puede
// entrar. Las usa el control de sesión de main.dart.
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../theme/calm_theme.dart';
import '../../widgets/calm_logo.dart';
import '../../widgets/calm_ui.dart';
import '../auth/widgets/auth_widgets.dart';

void _signOut() => FirebaseAuth.instance.signOut();

/// Esperando la sesión o los datos de la cuenta.
class SessionLoadingScreen extends StatelessWidget {
  const SessionLoadingScreen({super.key, this.canSignOut = false});

  /// Permite salir si los datos de la cuenta no llegan.
  final bool canSignOut;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: CalmColors.background,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CalmLoader(),
            if (canSignOut) ...[
              const SizedBox(height: CalmSpace.lg),
              Text('Cargando los datos de tu cuenta…', style: CalmType.body),
              const SizedBox(height: CalmSpace.md),
              const TextButton(
                  onPressed: _signOut, child: Text('Cerrar sesión')),
            ],
          ],
        ),
      ),
    );
  }
}

/// No se pudo leer la cuenta o su rol no es válido.
class SessionErrorScreen extends StatelessWidget {
  const SessionErrorScreen({
    super.key,
    required this.onRetry,
    this.title = 'No pudimos cargar tu cuenta',
    this.message = 'Revisa tu conexión e intenta de nuevo.',
  });

  final VoidCallback onRetry;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return _SessionMessage(
      icon: Icons.cloud_off_rounded,
      title: title,
      message: message,
      primaryLabel: 'Reintentar',
      onPrimary: onRetry,
      secondaryLabel: 'Cerrar sesión',
      onSecondary: _signOut,
    );
  }
}

/// Psicólogo pendiente de aprobación o rechazado.
class PendingAccountScreen extends StatelessWidget {
  const PendingAccountScreen({
    super.key,
    this.rejected = false,
    this.reason = '',
  });

  final bool rejected;

  /// Motivo que escribió el administrador.
  final String reason;

  @override
  Widget build(BuildContext context) {
    if (rejected) {
      return _SessionMessage(
        icon: Icons.block_rounded,
        title: 'Solicitud no aprobada',
        message: reason.isEmpty
            ? 'Tu solicitud como psicólogo no fue aprobada.'
            : 'Tu solicitud como psicólogo no fue aprobada.\n'
                'Motivo: $reason',
        secondaryLabel: 'Cerrar sesión',
        onSecondary: _signOut,
      );
    }
    return const _SessionMessage(
      icon: Icons.hourglass_top_rounded,
      title: 'Cuenta en revisión',
      message: 'Tu cuenta de psicólogo está siendo verificada.\n'
          'Te notificaremos cuando sea aprobada.',
      secondaryLabel: 'Cerrar sesión',
      onSecondary: _signOut,
    );
  }
}

/// Ruta que el rol de la cuenta no puede abrir.
class NoAccessScreen extends StatelessWidget {
  const NoAccessScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return _SessionMessage(
      icon: Icons.lock_outline_rounded,
      title: 'No tienes acceso a esta pantalla',
      primaryLabel: 'Volver al inicio',
      onPrimary: () => Navigator.of(context)
          .pushNamedAndRemoveUntil('/', (route) => false),
    );
  }
}

/// Tarjeta centrada con el logo de fondo arriba.
class _SessionMessage extends StatelessWidget {
  const _SessionMessage({
    required this.icon,
    required this.title,
    this.message,
    this.primaryLabel,
    this.onPrimary,
    this.secondaryLabel,
    this.onSecondary,
  });

  final IconData icon;
  final String title;
  final String? message;
  final String? primaryLabel;
  final VoidCallback? onPrimary;
  final String? secondaryLabel;
  final VoidCallback? onSecondary;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: CalmColors.background,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(CalmSpace.lg),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  CalmHero(
                    padding: const EdgeInsets.symmetric(vertical: 30),
                    child: SizedBox(
                      width: double.infinity,
                      child: Center(
                        child: Container(
                          width: 76,
                          height: 76,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.16),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(icon, size: 36, color: Colors.white),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: CalmSpace.lg),
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: CalmType.display.copyWith(fontSize: 22),
                  ),
                  if (message != null) ...[
                    const SizedBox(height: CalmSpace.sm),
                    Text(
                      message!,
                      textAlign: TextAlign.center,
                      style: CalmType.body,
                    ),
                  ],
                  const SizedBox(height: CalmSpace.xl),
                  if (primaryLabel != null)
                    AuthPrimaryButton(
                      label: primaryLabel!,
                      showArrow: false,
                      onPressed: onPrimary,
                    ),
                  if (secondaryLabel != null) ...[
                    const SizedBox(height: CalmSpace.sm),
                    TextButton(
                      onPressed: onSecondary,
                      child: Text(secondaryLabel!),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
