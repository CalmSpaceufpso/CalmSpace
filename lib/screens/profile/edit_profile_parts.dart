// Piezas de "Datos personales", comunes a paciente y psicólogo.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../theme/calm_theme.dart';
import '../../widgets/calm_icon.dart';
import '../auth/widgets/account_form.dart';
import '../auth/widgets/auth_widgets.dart';
import '../patient/patient_card.dart';
import 'profile_parts.dart';
import '../../widgets/calm_ui.dart';

/// Cabecera, foto, contenido y botón de guardar.
class EditProfileLayout extends StatelessWidget {
  const EditProfileLayout({
    super.key,
    required this.formKey,
    required this.name,
    required this.photoUrl,
    required this.saving,
    required this.onPickImage,
    required this.onChangePassword,
    required this.onSave,
    required this.children,
  });

  final GlobalKey<FormState> formKey;
  final String name;
  final String? photoUrl;
  final bool saving;
  final VoidCallback onPickImage;
  final VoidCallback onChangePassword;
  final VoidCallback onSave;

  /// Tarjetas con los campos de cada rol.
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final side = width > 594 ? (width - 560) / 2 : patientMargin;

    return Scaffold(
      backgroundColor: patientBackground,
      body: Form(
        key: formKey,
        child: SingleChildScrollView(
          child: Stack(
            children: [
              const Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: 220,
                child: CustomPaint(painter: ProfileWavePainter()),
              ),
              SafeArea(
                bottom: false,
                child: Padding(
                  padding: EdgeInsets.fromLTRB(side, patientGap, side, 28),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const _Header(),
                      const SizedBox(height: 18),
                      Center(
                        child: ProfilePhoto(
                          name: name,
                          photoUrl: photoUrl,
                          saving: false,
                          onChange: onPickImage,
                        ),
                      ),
                      const SizedBox(height: 22),
                      for (final child in children) ...[
                        child,
                        const SizedBox(height: patientGap),
                      ],
                      PatientCard(
                        padding: EdgeInsets.zero,
                        child: _PasswordRow(onTap: onChangePassword),
                      ),
                      const SizedBox(height: 22),
                      AuthPrimaryButton(
                        label: 'Guardar cambios',
                        loadingLabel: 'Guardando',
                        showArrow: false,
                        isLoading: saving,
                        onPressed: saving ? null : onSave,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Tarjeta con título opcional y campos separados.
class EditProfileCard extends StatelessWidget {
  const EditProfileCard({super.key, this.title, required this.children});

  final String? title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return PatientCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (title != null) ...[
            Text(title!, style: patientTitle(size: 16)),
            const SizedBox(height: patientGap),
          ],
          for (final (index, child) in children.indexed) ...[
            if (index > 0) const SizedBox(height: patientGap),
            child,
          ],
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        CalmBackButton(color: Colors.white),
        Expanded(
          child: Text(
            'Datos personales',
            textAlign: TextAlign.center,
            style: patientTitle(size: 17),
          ),
        ),
        // Equilibra el botón para que el título quede centrado.
        const SizedBox(width: 48),
      ],
    );
  }
}

/// Etiqueta de un campo.
class FieldLabel extends StatelessWidget {
  const FieldLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text(text,
            style: patientTitle(size: 13)
                .copyWith(color: CalmColors.textSecondary)),
      );
}

/// Etiqueta y campo con el aspecto de los del registro. Con varias líneas no
/// lleva icono y muestra el contador de [maxLength].
class ProfileField extends StatelessWidget {
  const ProfileField({
    super.key,
    required this.label,
    this.icon,
    this.iconWidget,
    this.controller,
    this.initialValue,
    this.hint = '',
    this.help,
    this.suffix,
    this.readOnly = false,
    this.canFocus = true,
    this.keyboardType,
    this.inputFormatters,
    this.textCapitalization = TextCapitalization.none,
    this.multiline = false,
    this.maxLength,
    this.onTap,
    this.validator,
  });

  final String label;

  /// Nombre de un icono de [CalmIcon]; si no hay, [iconWidget].
  final String? icon;
  final Widget? iconWidget;
  final TextEditingController? controller;
  final String? initialValue;
  final String hint;
  final String? help;
  final Widget? suffix;
  final bool readOnly;
  final bool canFocus;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final TextCapitalization textCapitalization;
  final bool multiline;
  final int? maxLength;
  final VoidCallback? onTap;
  final FormFieldValidator<String>? validator;

  InputDecoration _decoration() {
    final base = authInputDecoration(
      hint: hint,
      icon: iconWidget ??
          (icon == null ? const SizedBox() : CalmIcon(icon!, size: 22)),
      suffix: suffix == null
          ? null
          : Padding(
              padding: const EdgeInsets.only(right: 18),
              child: suffix,
            ),
      filled: true,
    );
    if (!multiline) return base;
    return InputDecoration(
      hintText: hint,
      hintStyle: base.hintStyle,
      filled: true,
      fillColor: CalmColors.fill,
      hoverColor: Colors.transparent,
      contentPadding: const EdgeInsets.all(16),
      enabledBorder: base.enabledBorder,
      focusedBorder: base.focusedBorder,
      errorBorder: base.errorBorder,
      focusedErrorBorder: base.focusedErrorBorder,
      errorStyle: base.errorStyle,
      counterStyle: GoogleFonts.inter(
          fontSize: 12, color: CalmColors.textFaint),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FieldLabel(label),
        TextFormField(
          controller: controller,
          initialValue: initialValue,
          readOnly: readOnly,
          canRequestFocus: canFocus,
          keyboardType: keyboardType,
          inputFormatters: inputFormatters,
          textCapitalization: textCapitalization,
          minLines: multiline ? 4 : 1,
          maxLines: multiline ? 8 : 1,
          maxLength: maxLength,
          onTap: onTap,
          validator: validator,
          style: GoogleFonts.inter(
            fontSize: 15,
            height: multiline ? 1.4 : null,
            color: canFocus ? CalmColors.text : CalmColors.textSecondary,
          ),
          decoration: _decoration(),
        ),
        if (help != null) ...[
          const SizedBox(height: 4),
          Text(help!,
              style: patientSubtitle(size: 12)
                  .copyWith(color: CalmColors.textFaint)),
        ],
      ],
    );
  }
}

class _PasswordRow extends StatelessWidget {
  const _PasswordRow({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(patientRadius),
        child: Padding(
          padding: const EdgeInsets.all(patientPadding),
          child: Row(
            children: [
              const PatientIconBox(icon: 'candado'),
              const SizedBox(width: patientPadding),
              Expanded(
                child: Text('Cambiar contraseña',
                    style: patientTitle(size: 15)),
              ),
              const Icon(Icons.chevron_right_rounded,
                  color: CalmColors.textFaint),
            ],
          ),
        ),
      ),
    );
  }
}
