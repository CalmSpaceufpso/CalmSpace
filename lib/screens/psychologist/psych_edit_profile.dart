// "Datos personales" del psicólogo. Solo dibuja: la carga y el guardado siguen
// en EditProfileScreen.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../models/user_profile.dart';
import '../../theme/calm_theme.dart';
import '../../widgets/calm_chip.dart';
import '../../widgets/calm_icon.dart';
import '../auth/widgets/account_form.dart';
import '../patient/patient_card.dart';
import '../profile/edit_profile_parts.dart';

/// Máximo de la descripción en Editar perfil.
const int _descriptionLimit = 500;

class PsychEditProfileView extends StatelessWidget {
  const PsychEditProfileView({
    super.key,
    required this.formKey,
    required this.name,
    required this.email,
    required this.license,
    required this.specialty,
    required this.years,
    required this.price,
    required this.description,
    required this.areas,
    required this.photoUrl,
    required this.saving,
    required this.onSpecialty,
    required this.onToggleArea,
    required this.onPickImage,
    required this.onChangePassword,
    required this.onSave,
  });

  final GlobalKey<FormState> formKey;
  final TextEditingController name;
  final String email;

  /// Cédula; no se puede cambiar para no alterar un perfil verificado.
  final String license;
  final String specialty;
  final TextEditingController years;

  /// Valor por sesión en pesos; vacío si no se ha definido.
  final TextEditingController price;
  final TextEditingController description;
  final Set<String> areas;
  final String? photoUrl;
  final bool saving;
  final ValueChanged<String> onSpecialty;
  final ValueChanged<String> onToggleArea;
  final VoidCallback onPickImage;
  final VoidCallback onChangePassword;
  final VoidCallback onSave;

  static String? _required(String? value) =>
      (value ?? '').trim().isEmpty ? 'Requerido' : null;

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
          title: 'Datos de la cuenta',
          children: [
            ProfileField(
              label: 'Nombre completo',
              icon: 'perfil',
              controller: name,
              textCapitalization: TextCapitalization.words,
              validator: _required,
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
              label: 'Cédula profesional',
              icon: 'escudo',
              initialValue: license.isEmpty ? 'Sin registrar' : license,
              readOnly: true,
              canFocus: false,
              suffix: const CalmIcon('candado', size: 20, active: false),
              help: 'La cédula no se puede cambiar.',
            ),
          ],
        ),
        EditProfileCard(
          title: 'Perfil profesional',
          children: [
            _specialtyField(),
            ProfileField(
              label: 'Años de experiencia',
              icon: 'reloj',
              controller: years,
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(2),
              ],
              validator: (v) => int.tryParse((v ?? '').trim()) == null
                  ? 'Escribe un número'
                  : null,
            ),
            ProfileField(
              label: 'Valor por sesión (COP)',
              icon: 'grafica',
              controller: price,
              hint: 'Por ejemplo, 80000',
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(8),
              ],
              help: 'Lo ven los pacientes y se guarda en cada cita nueva.',
            ),
            ProfileField(
              label: 'Sobre mí',
              controller: description,
              hint: 'Cuéntanos sobre tu enfoque profesional',
              multiline: true,
              maxLength: _descriptionLimit,
              textCapitalization: TextCapitalization.sentences,
              validator: _required,
            ),
          ],
        ),
        EditProfileCard(
          title: 'Áreas de atención',
          children: [
            Text(
              'Aparecen en tu perfil y ayudan a que te encuentren.',
              style: patientSubtitle(size: 13),
            ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final area in psychologyAreas)
                  CalmFilterChip(
                    label: area,
                    selected: areas.contains(area),
                    onTap: () => onToggleArea(area),
                  ),
              ],
            ),
          ],
        ),
      ],
    );
  }

  Widget _specialtyField() {
    // Una especialidad guardada que ya no está en la lista se conserva.
    final options = [
      ...psychologySpecialties,
      if (specialty.isNotEmpty && !psychologySpecialties.contains(specialty))
        specialty,
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const FieldLabel('Especialidad'),
        DropdownButtonFormField<String>(
          initialValue: specialty.isEmpty ? null : specialty,
          isExpanded: true,
          menuMaxHeight: 320,
          dropdownColor: Colors.white,
          borderRadius: BorderRadius.circular(CalmRadius.field),
          style: GoogleFonts.inter(fontSize: 15, color: CalmColors.text),
          icon: const Icon(Icons.keyboard_arrow_down_rounded,
              color: CalmColors.textFaint),
          decoration: authInputDecoration(
            hint: 'Elige tu especialidad',
            icon: const CalmIcon('usuario_check', size: 22),
            filled: true,
          ),
          items: [
            for (final option in options)
              DropdownMenuItem(
                value: option,
                child: Text(option, overflow: TextOverflow.ellipsis),
              ),
          ],
          onChanged: (value) {
            if (value != null) onSpecialty(value);
          },
          validator: _required,
        ),
      ],
    );
  }
}
