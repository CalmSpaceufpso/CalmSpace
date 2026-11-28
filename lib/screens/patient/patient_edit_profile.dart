// "Datos personales" del paciente. Solo dibuja: la carga y el guardado siguen
// en EditProfileScreen.
import 'package:flutter/material.dart';

import '../../theme/calm_theme.dart';
import '../../widgets/calm_icon.dart';
import '../profile/edit_profile_parts.dart';

class PatientEditProfileView extends StatelessWidget {
  const PatientEditProfileView({
    super.key,
    required this.formKey,
    required this.name,
    required this.email,
    required this.phone,
    required this.birthDate,
    required this.photoUrl,
    required this.saving,
    required this.onPickImage,
    required this.onPickDate,
    required this.onChangePassword,
    required this.onSave,
  });

  final GlobalKey<FormState> formKey;
  final TextEditingController name;
  final String email;
  final TextEditingController phone;
  final TextEditingController birthDate;
  final String? photoUrl;
  final bool saving;
  final VoidCallback onPickImage;
  final VoidCallback onPickDate;
  final VoidCallback onChangePassword;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    return EditProfileLayout(
      formKey: formKey,
      name: name.text,
      photoUrl: photoUrl,
      saving: saving,
      onPickImage: onPickImage,
      onChangePassword: onChangePassword,
      onSave: onSave,
      children: [
        EditProfileCard(
          children: [
            ProfileField(
              label: 'Nombre completo',
              icon: 'perfil',
              controller: name,
              textCapitalization: TextCapitalization.words,
              validator: (v) =>
                  (v ?? '').trim().isEmpty ? 'Requerido' : null,
            ),
            ProfileField(
              label: 'Correo electrónico',
              icon: 'correo',
              initialValue: email,
              readOnly: true,
              canFocus: false,
              suffix: const CalmIcon('candado', size: 20, active: false),
              help: 'El correo no se puede cambiar.',
            ),
            ProfileField(
              label: 'Teléfono',
              // No hay un icono propio de teléfono.
              iconWidget: const Icon(Icons.phone_outlined,
                  size: 22, color: CalmColors.primary),
              controller: phone,
              hint: '(55) 1234 5678',
              keyboardType: TextInputType.phone,
            ),
            ProfileField(
              label: 'Fecha de nacimiento',
              icon: 'agenda',
              controller: birthDate,
              hint: 'DD / MM / AAAA',
              readOnly: true,
              onTap: onPickDate,
            ),
          ],
        ),
      ],
    );
  }
}
