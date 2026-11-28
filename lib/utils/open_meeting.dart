import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../widgets/calm_toast.dart';

/// Abre la videollamada de una cita, o avisa si no se puede.
Future<void> openMeeting(BuildContext context, String? url) async {
  void say(String text, [CalmToastKind kind = CalmToastKind.info]) {
    if (context.mounted) showCalmToast(context, text, kind: kind);
  }

  if (url == null || url.isEmpty) {
    say('El psicólogo aún no ha asignado un link.');
    return;
  }
  final uri = Uri.tryParse(url);
  if (uri != null && await canLaunchUrl(uri)) {
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  } else {
    say('No se pudo abrir el enlace.', CalmToastKind.error);
  }
}
