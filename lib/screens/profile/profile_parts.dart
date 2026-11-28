// Piezas del perfil que comparten paciente y psicólogo.
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';

import '../../theme/calm_motion.dart';
import '../../theme/calm_theme.dart';
import '../../utils/password_reset.dart';
import '../../utils/sign_out.dart';
import '../../widgets/calm_icon.dart';
import '../../widgets/calm_toast.dart';
import '../../widgets/profile_avatar.dart';
import '../auth/legal_screen.dart';
import '../auth/widgets/account_form.dart';
import '../patient/patient_card.dart';

/// Aviso de las filas que aún no tienen pantalla.
void showComingSoon(BuildContext context) => showCalmToast(
      context,
      'Próximamente',
      message: 'Esta opción aún no está disponible.',
      kind: CalmToastKind.info,
    );

/// Elige una foto, con la misma reducción que Editar perfil, y la guarda en
/// [user].
Future<void> changeProfilePhoto(
  BuildContext context,
  DocumentReference<Map<String, dynamic>> user,
) async {
  try {
    final image = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 300,
      maxHeight: 300,
      imageQuality: 40,
    );
    if (image == null) return;
    final bytes = await image.readAsBytes();
    await user.set(
      {'photoUrl': 'data:image/jpeg;base64,${base64Encode(bytes)}'},
      SetOptions(merge: true),
    );
    if (context.mounted) showCalmToast(context, '¡Foto actualizada!');
  } catch (e) {
    debugPrint('No se pudo cambiar la foto: $e');
    if (context.mounted) {
      showAuthError(context, 'No se pudo cambiar la foto.');
    }
  }
}

/// Hoja de "Privacidad y seguridad".
Future<void> showPrivacyOptions(BuildContext context) async {
  final choice = await showModalBottomSheet<_PrivacyChoice>(
    context: context,
    useSafeArea: true,
    backgroundColor: Colors.white,
    constraints: const BoxConstraints(maxWidth: 560),
    shape: const RoundedRectangleBorder(
      borderRadius:
          BorderRadius.vertical(top: Radius.circular(CalmRadius.sheet)),
    ),
    builder: (_) => const _PrivacySheet(),
  );
  if (!context.mounted) return;
  switch (choice) {
    case _PrivacyChoice.policy:
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => const LegalScreen(document: LegalDocument.privacy),
        ),
      );
    case _PrivacyChoice.password:
      await sendPasswordReset(context);
    case null:
      break;
  }
}

/// Foto de 128 con el botón de cámara.
class ProfilePhoto extends StatelessWidget {
  const ProfilePhoto({
    super.key,
    required this.name,
    required this.photoUrl,
    required this.saving,
    required this.onChange,
  });

  final String name;
  final String? photoUrl;
  final bool saving;
  final VoidCallback onChange;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: 128,
      child: Stack(
        children: [
          ProfileAvatar(name: name, photoUrl: photoUrl, size: 128),
          if (saving)
            const Center(
              child: CircularProgressIndicator(color: CalmColors.primary),
            ),
          Positioned(
            right: 0,
            bottom: 0,
            child: Material(
              color: CalmColors.primary,
              shape: const CircleBorder(
                side: BorderSide(color: Colors.white, width: 3),
              ),
              child: IconButton(
                tooltip: 'Cambiar foto',
                icon: const CalmIcon('camara', size: 20, color: Colors.white),
                onPressed: saving ? null : onChange,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class ProfileStat extends StatelessWidget {
  const ProfileStat(
      {super.key, required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: CountUp(
              value,
              style: patientTitle(size: 19, weight: FontWeight.w700),
            ),
          ),
          Text(label,
              style: patientSubtitle(size: 13)
                  .copyWith(color: CalmColors.textFaint)),
        ],
      ),
    );
  }
}

class ProfileMenu extends StatelessWidget {
  const ProfileMenu({super.key, required this.items});

  /// Icono, texto y acción de cada fila.
  final List<(String, String, VoidCallback)> items;

  @override
  Widget build(BuildContext context) {
    return PatientCard(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Material(
        type: MaterialType.transparency,
        child: Column(
          children: [
            for (final (index, (icon, label, onTap)) in items.indexed) ...[
              if (index > 0)
                // Empieza donde empieza el texto.
                const Divider(
                  height: 1,
                  indent: patientPadding * 2 + 40,
                  endIndent: patientPadding,
                  color: CalmColors.border,
                ),
              InkWell(
                onTap: onTap,
                hoverColor: CalmColors.fill,
                splashColor: CalmColors.tint,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: patientPadding, vertical: 9),
                  child: Row(
                    children: [
                      PatientIconBox(icon: icon),
                      const SizedBox(width: patientPadding),
                      Expanded(
                        child: Text(label, style: patientTitle(size: 15)),
                      ),
                      // No hay un icono propio de "siguiente".
                      const Icon(Icons.chevron_right_rounded,
                          color: CalmColors.textFaint),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class SignOutButton extends StatelessWidget {
  const SignOutButton({super.key});

  @override
  Widget build(BuildContext context) {
    // Blanco con borde y sombra, como las tarjetas; el rojo queda en el
    // texto y el icono.
    return Pressable(
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(CalmRadius.button),
          boxShadow: CalmShadows.soft,
        ),
        child: OutlinedButton.icon(
          onPressed: () => confirmSignOut(context),
          style: OutlinedButton.styleFrom(
            backgroundColor: Colors.white,
            foregroundColor: CalmColors.errorText,
            side: const BorderSide(color: CalmColors.border),
            minimumSize: const Size.fromHeight(56),
            shape: const StadiumBorder(),
            visualDensity: VisualDensity.standard,
            textStyle:
                GoogleFonts.inter(fontSize: 15, fontWeight: FontWeight.w700),
          ),
          // No hay un icono propio de salir.
          icon: const Icon(Icons.logout_rounded, size: 20),
          label: const Text('Cerrar sesión'),
        ),
      ),
    );
  }
}

enum _PrivacyChoice { policy, password }

class _PrivacySheet extends StatelessWidget {
  const _PrivacySheet();

  @override
  Widget build(BuildContext context) {
    Widget option(String icon, String label, _PrivacyChoice choice) =>
        ListTile(
          leading: PatientIconBox(icon: icon),
          title: Text(label, style: patientTitle(size: 15)),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(CalmRadius.field),
          ),
          onTap: () => Navigator.pop(context, choice),
        );

    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 20, 8, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Text('Privacidad y seguridad', style: patientTitle()),
          ),
          const SizedBox(height: 8),
          option('escudo', 'Política de privacidad', _PrivacyChoice.policy),
          option('candado', 'Cambiar contraseña', _PrivacyChoice.password),
        ],
      ),
    );
  }
}

/// Franja azul con borde en onda detrás de la foto.
class ProfileWavePainter extends CustomPainter {
  const ProfileWavePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFBDD3F8), patientBackground],
        ).createShader(rect),
    );

    final w = size.width, h = size.height;
    final wave = Path()
      ..moveTo(0, h * 0.62)
      ..cubicTo(w * 0.3, h * 0.45, w * 0.7, h * 0.18, w, h * 0.28)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(
      wave,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            patientBackground.withValues(alpha: 0.75),
            patientBackground,
          ],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(ProfileWavePainter oldDelegate) => false;
}
