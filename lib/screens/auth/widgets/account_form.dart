// Formulario del paso 1 del registro, común a paciente y psicólogo.
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:google_fonts/google_fonts.dart';

import '../legal_screen.dart';
import 'auth_widgets.dart';

const String _assets = 'assets/images/register';
const Color _fieldBg = Color(0xFFEEF2F9);
const Color _green = Color(0xFF1BA383);

final RegExp _emailFormat = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

/// Formato `nombre@dominio.com`.
bool isValidEmail(String email) => _emailFormat.hasMatch(email.trim());

void showAuthError(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content:
          Text(message, style: GoogleFonts.inter(fontWeight: FontWeight.w500)),
      backgroundColor: Colors.redAccent,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ),
  );
}

/// Datos de la cuenta. Viven en la pantalla del paso 1 para conservarse al
/// volver desde el paso 2; la contraseña solo existe en memoria.
class AccountControllers {
  final name = TextEditingController();
  final email = TextEditingController();
  final password = TextEditingController();
  final confirm = TextEditingController();

  void dispose() {
    name.dispose();
    email.dispose();
    password.dispose();
    confirm.dispose();
  }
}

/// Nombre, correo, contraseña con barra de seguridad y confirmación.
class AccountFields extends StatefulWidget {
  const AccountFields({
    super.key,
    required this.controllers,
    this.nameIconColor,
  });

  final AccountControllers controllers;

  /// Color del icono de nombre cuando el diseño no usa el original.
  final Color? nameIconColor;

  @override
  State<AccountFields> createState() => _AccountFieldsState();
}

class _AccountFieldsState extends State<AccountFields> {
  bool _obscure = true;

  AccountControllers get _data => widget.controllers;

  bool get _emailOk => isValidEmail(_data.email.text);

  bool get _confirmOk =>
      _data.password.text.length >= 6 &&
      _data.confirm.text == _data.password.text;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AuthField(
          controller: _data.name,
          hint: 'Nombre completo',
          icon: SvgPicture.asset(
            '$_assets/icono_nombre.svg',
            colorFilter: widget.nameIconColor == null
                ? null
                : ColorFilter.mode(widget.nameIconColor!, BlendMode.srcIn),
          ),
          textCapitalization: TextCapitalization.words,
          validator: (v) => (v ?? '').trim().isEmpty ? 'Requerido' : null,
        ),
        const SizedBox(height: 17),
        AuthField(
          controller: _data.email,
          hint: 'Correo electrónico',
          icon: SvgPicture.asset('$_assets/icono_correo.svg'),
          keyboardType: TextInputType.emailAddress,
          onChanged: (_) => setState(() {}),
          suffix: _emailOk ? const _ValidMark() : null,
          validator: (v) {
            if ((v ?? '').trim().isEmpty) return 'Requerido';
            if (!_emailOk) return 'Correo inválido';
            return null;
          },
        ),
        const SizedBox(height: 14.6),
        AuthField(
          controller: _data.password,
          hint: 'Contraseña',
          icon: SvgPicture.asset('$_assets/icono_contrasena.svg'),
          obscureText: _obscure,
          onChanged: (_) => setState(() {}),
          suffix: _SuffixSlot(
            // El botón mide 40 px y el icono 23.6: se descuenta la
            // diferencia para que el ojo quede al mismo margen que el check.
            rightInset: _SuffixSlot.inset - (40 - 23.6) / 2,
            child: IconButton(
              onPressed: () => setState(() => _obscure = !_obscure),
              style: IconButton.styleFrom(
                fixedSize: const Size.square(40),
                minimumSize: const Size.square(40),
                padding: EdgeInsets.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                visualDensity: VisualDensity.standard,
              ),
              icon: _obscure
                  ? SvgPicture.asset('$_assets/icono_ocultar.svg',
                      semanticsLabel: 'Mostrar contraseña')
                  // El diseño solo trae el icono de contraseña oculta.
                  : const Icon(Icons.visibility_outlined,
                      color: authGrey,
                      size: 23,
                      semanticLabel: 'Ocultar contraseña'),
            ),
          ),
          validator: (v) =>
              (v ?? '').length < 6 ? 'Mínimo 6 caracteres' : null,
        ),
        const SizedBox(height: 9),
        _StrengthBar(password: _data.password.text.trim()),
        const SizedBox(height: 15),
        AuthField(
          controller: _data.confirm,
          hint: 'Confirmar contraseña',
          icon: SvgPicture.asset('$_assets/icono_contrasena.svg'),
          obscureText: _obscure,
          onChanged: (_) => setState(() {}),
          suffix: _confirmOk ? const _ValidMark() : null,
          validator: (v) {
            if ((v ?? '').isEmpty) return 'Confirma tu contraseña';
            if (v != _data.password.text) {
              return 'Las contraseñas no coinciden';
            }
            return null;
          },
        ),
      ],
    );
  }
}

/// Campo redondeado del registro.
class AuthField extends StatelessWidget {
  const AuthField({
    super.key,
    required this.controller,
    required this.hint,
    required this.icon,
    required this.validator,
    this.suffix,
    this.obscureText = false,
    this.keyboardType,
    this.textCapitalization = TextCapitalization.none,
    this.onChanged,
  });

  final TextEditingController controller;
  final String hint;
  final Widget icon;
  final FormFieldValidator<String> validator;
  final Widget? suffix;
  final bool obscureText;
  final TextInputType? keyboardType;
  final TextCapitalization textCapitalization;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      validator: validator,
      onChanged: onChanged,
      obscureText: obscureText,
      keyboardType: keyboardType,
      textCapitalization: textCapitalization,
      style: GoogleFonts.inter(fontSize: 14.59, color: authDark),
      decoration: authInputDecoration(hint: hint, icon: icon, suffix: suffix),
    );
  }
}

/// Aspecto de los campos del registro.
InputDecoration authInputDecoration({
  required String hint,
  required Widget icon,
  Widget? suffix,
}) {
  OutlineInputBorder border([Color? color, double width = 1.4]) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(30),
        borderSide: color == null
            ? BorderSide.none
            : BorderSide(color: color, width: width),
      );

  return InputDecoration(
    visualDensity: VisualDensity.standard,
    hintText: hint,
    hintStyle: GoogleFonts.inter(fontSize: 14.59, color: authGrey),
    filled: true,
    fillColor: _fieldBg,
    hoverColor: Colors.transparent,
    contentPadding: const EdgeInsets.symmetric(vertical: 14),
    prefixIconConstraints:
        const BoxConstraints(minWidth: 59.3, minHeight: 50),
    prefixIcon: SizedBox(
      width: 59.3,
      child: Align(
        alignment: Alignment.centerLeft,
        child: Padding(
          padding: const EdgeInsets.only(left: 18),
          child: SizedBox(width: 23, child: Center(child: icon)),
        ),
      ),
    ),
    suffixIconConstraints: const BoxConstraints(minWidth: 16, minHeight: 50),
    suffixIcon: suffix ?? const SizedBox(width: 16),
    enabledBorder: border(),
    focusedBorder: border(authBlue, 1.8),
    errorBorder: border(Colors.redAccent, 1.2),
    focusedErrorBorder: border(Colors.redAccent, 1.6),
  );
}

/// Espacio del icono derecho de un campo: lo centra en vertical sin estirarlo
/// ni cambiar la altura del campo.
class _SuffixSlot extends StatelessWidget {
  const _SuffixSlot({required this.child, this.rightInset = inset});

  /// Distancia entre el icono visible y el borde derecho del campo.
  static const double inset = 18.2;

  final Widget child;
  final double rightInset;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(right: rightInset),
      child: SizedBox(
        height: 50,
        child: Center(widthFactor: 1, child: child),
      ),
    );
  }
}

class _ValidMark extends StatelessWidget {
  const _ValidMark();

  @override
  Widget build(BuildContext context) =>
      const _SuffixSlot(child: AuthCheck(semanticLabel: 'Válido'));
}

/// Barra informativa: un tramo por cada regla cumplida. No bloquea el avance.
class _StrengthBar extends StatelessWidget {
  const _StrengthBar({required this.password});

  final String password;

  static const List<Color> _colors = [
    Color(0xFF3A67E0),
    Color(0xFF2F7DF0),
    Color(0xFF2BB8E0),
    _green,
  ];

  int get _score => [
        password.length >= 8,
        password.contains(RegExp(r'\p{Lu}', unicode: true)) &&
            password.contains(RegExp(r'\p{Ll}', unicode: true)),
        password.contains(RegExp(r'\d')),
        password.contains(RegExp(r'[^\p{L}\p{N}\s]', unicode: true)),
      ].where((met) => met).length;

  @override
  Widget build(BuildContext context) {
    final score = _score;
    final label = password.isEmpty
        ? ''
        : switch (score) {
            4 => 'Muy segura',
            3 => 'Segura',
            2 => 'Débil',
            _ => 'Muy débil',
          };

    return Padding(
      padding: const EdgeInsets.only(left: 1.2, right: 15.5),
      child: Row(
        children: [
          for (var i = 0; i < 4; i++) ...[
            Expanded(
              child: Container(
                height: 7.29,
                decoration: BoxDecoration(
                  color: i < score ? _colors[i] : const Color(0xFFE6EAF2),
                  borderRadius: BorderRadius.circular(3.65),
                ),
              ),
            ),
            if (i < 3) const SizedBox(width: 6.8),
          ],
          const SizedBox(width: 10),
          SizedBox(
            width: 77,
            child: Text(
              label,
              textAlign: TextAlign.right,
              maxLines: 1,
              style: GoogleFonts.inter(
                fontSize: 12.77,
                fontWeight: FontWeight.w700,
                color: score >= 3 ? _green : authGrey,
                height: 1.21,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Casilla de términos con enlaces a los dos documentos.
class TermsRow extends StatefulWidget {
  const TermsRow({super.key, required this.accepted, required this.onChanged});

  final bool accepted;
  final ValueChanged<bool> onChanged;

  @override
  State<TermsRow> createState() => _TermsRowState();
}

class _TermsRowState extends State<TermsRow> {
  late final TapGestureRecognizer _termsTap = TapGestureRecognizer()
    ..onTap = () => _openLegal(LegalDocument.terms);
  late final TapGestureRecognizer _privacyTap = TapGestureRecognizer()
    ..onTap = () => _openLegal(LegalDocument.privacy);

  @override
  void dispose() {
    _termsTap.dispose();
    _privacyTap.dispose();
    super.dispose();
  }

  void _openLegal(LegalDocument document) => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => LegalScreen(document: document)),
      );

  @override
  Widget build(BuildContext context) {
    final accepted = widget.accepted;
    final link = GoogleFonts.inter(color: authBlue);

    return Row(
      children: [
        Semantics(
          label: 'Acepto los Términos y la Política de privacidad',
          checked: accepted,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => widget.onChanged(!accepted),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(1.2, 8, 11.8, 8),
              child: Container(
                width: 20.97,
                height: 20.97,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: accepted ? authBlue : Colors.white,
                  borderRadius: BorderRadius.circular(4.56),
                  border: accepted
                      ? null
                      : Border.all(color: const Color(0xFF8A97AB), width: 1.5),
                ),
                child: accepted
                    ? SvgPicture.asset('$_assets/casilla_check.svg')
                    : null,
              ),
            ),
          ),
        ),
        Expanded(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text.rich(
              TextSpan(
                style: GoogleFonts.inter(fontSize: 13.68, color: authDark),
                children: [
                  const TextSpan(text: 'Acepto los '),
                  TextSpan(
                      text: 'Términos', style: link, recognizer: _termsTap),
                  const TextSpan(text: ' y la '),
                  TextSpan(
                      text: 'Política de privacidad',
                      style: link,
                      recognizer: _privacyTap),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// "¿Ya tienes cuenta? Inicia sesión".
class LoginLink extends StatelessWidget {
  const LoginLink({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          '¿Ya tienes cuenta?',
          style: GoogleFonts.inter(
            fontSize: 15.5,
            color: const Color(0xFF7C8AA0),
            height: 1.21,
          ),
        ),
        TextButton(
          onPressed: () => Navigator.pushReplacementNamed(context, '/login'),
          style: TextButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            minimumSize: Size.zero,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            visualDensity: VisualDensity.standard,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Inicia sesión',
                style: GoogleFonts.inter(
                  fontSize: 17.32,
                  fontWeight: FontWeight.w700,
                  color: authBlue,
                  height: 1.21,
                ),
              ),
              const SizedBox(height: 1.5),
              SvgPicture.asset('$_assets/subrayado_login.svg'),
            ],
          ),
        ),
      ],
    );
  }
}
