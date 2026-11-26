import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:google_fonts/google_fonts.dart';

import 'interests_screen.dart';
import 'legal_screen.dart';
import 'widgets/auth_widgets.dart';

const String _assets = 'assets/images/register';
const Color _fieldBg = Color(0xFFEEF2F9);
const Color _green = Color(0xFF1BA383);

/// Registro de paciente, paso 1 de 2 (Figma CALMSPACE #6:2346).
/// La cuenta se crea al terminar el paso 2.
class CreateAccountScreen extends StatefulWidget {
  const CreateAccountScreen({super.key});

  @override
  State<CreateAccountScreen> createState() => _CreateAccountScreenState();
}

class _CreateAccountScreenState extends State<CreateAccountScreen> {
  static final RegExp _emailFormat = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();

  late final TapGestureRecognizer _termsTap = TapGestureRecognizer()
    ..onTap = () => _openLegal(LegalDocument.terms);
  late final TapGestureRecognizer _privacyTap = TapGestureRecognizer()
    ..onTap = () => _openLegal(LegalDocument.privacy);

  bool _obscure = true;
  bool _terms = false;

  /// Se conserva aquí para no perderlo al volver desde el paso 2.
  final Set<String> _interests = {};

  bool get _emailOk => _emailFormat.hasMatch(_emailCtrl.text.trim());

  bool get _confirmOk =>
      _passwordCtrl.text.length >= 6 &&
      _confirmCtrl.text == _passwordCtrl.text;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _confirmCtrl.dispose();
    _termsTap.dispose();
    _privacyTap.dispose();
    super.dispose();
  }

  void _openLegal(LegalDocument document) => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => LegalScreen(document: document)),
      );

  Future<void> _continue() async {
    if (!_formKey.currentState!.validate()) return;
    if (!_terms) {
      _showError('Debes aceptar los Términos y Condiciones.');
      return;
    }
    FocusScope.of(context).unfocus();
    // El paso 2 devuelve un mensaje si hay que corregir datos de este paso.
    final error = await Navigator.push<String>(
      context,
      MaterialPageRoute(
        builder: (_) => InterestsScreen(
          name: _nameCtrl.text.trim(),
          email: _emailCtrl.text.trim(),
          password: _passwordCtrl.text.trim(),
          selected: _interests,
        ),
      ),
    );
    if (error != null && mounted) _showError(error);
  }

  void _showError(String message) => ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message,
              style: GoogleFonts.inter(fontWeight: FontWeight.w500)),
          backgroundColor: Colors.redAccent,
          behavior: SnackBarBehavior.floating,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return AuthStepLayout(
      backgroundAsset: '$_assets/fondo.svg',
      backgroundLeft: 71.13,
      backgroundWidth: 527.05,
      header: const AuthStepHeader(
        stepLabel: 'Paso 1 de 2',
        title: 'Crea tu cuenta',
        titleSize: 25.53,
        designTop: 52.9,
        progressOffset: 41.9,
        titleOffset: 62.9,
        height: 153.2,
        firstBarWidth: 66.56,
        secondBarWidth: 69.3,
        barGap: 11,
        secondBarActive: false,
      ),
      sheetPadding: const EdgeInsets.fromLTRB(22.5, 30, 22.5, 24),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Empieza tu camino hacia el bienestar',
              style: GoogleFonts.inter(
                  fontSize: 15.5, color: authGrey, height: 1.21),
            ),
            const SizedBox(height: 22.7),
            _AuthField(
              controller: _nameCtrl,
              hint: 'Nombre completo',
              icon: '$_assets/icono_nombre.svg',
              textCapitalization: TextCapitalization.words,
              validator: (v) =>
                  (v ?? '').trim().isEmpty ? 'Requerido' : null,
            ),
            const SizedBox(height: 17),
            _AuthField(
              controller: _emailCtrl,
              hint: 'Correo electrónico',
              icon: '$_assets/icono_correo.svg',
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
            _AuthField(
              controller: _passwordCtrl,
              hint: 'Contraseña',
              icon: '$_assets/icono_contrasena.svg',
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
            _StrengthBar(password: _passwordCtrl.text.trim()),
            const SizedBox(height: 15),
            _AuthField(
              controller: _confirmCtrl,
              hint: 'Confirmar contraseña',
              icon: '$_assets/icono_contrasena.svg',
              obscureText: _obscure,
              onChanged: (_) => setState(() {}),
              suffix: _confirmOk ? const _ValidMark() : null,
              validator: (v) {
                if ((v ?? '').isEmpty) return 'Confirma tu contraseña';
                if (v != _passwordCtrl.text) {
                  return 'Las contraseñas no coinciden';
                }
                return null;
              },
            ),
            const SizedBox(height: 27),
            _termsRow(),
            const SizedBox(height: 28.8),
            AuthPrimaryButton(label: 'Continuar', onPressed: _continue),
            const SizedBox(height: 32),
            const _LoginLink(),
          ],
        ),
      ),
    );
  }

  Widget _termsRow() {
    final link = GoogleFonts.inter(color: authBlue);

    return Row(
      children: [
        Semantics(
          label: 'Acepto los Términos y la Política de privacidad',
          checked: _terms,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => setState(() => _terms = !_terms),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(1.2, 8, 11.8, 8),
              child: Container(
                width: 20.97,
                height: 20.97,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: _terms ? authBlue : Colors.white,
                  borderRadius: BorderRadius.circular(4.56),
                  border: _terms
                      ? null
                      : Border.all(color: const Color(0xFF8A97AB), width: 1.5),
                ),
                child: _terms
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

class _AuthField extends StatelessWidget {
  const _AuthField({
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
  final String icon;
  final FormFieldValidator<String> validator;
  final Widget? suffix;
  final bool obscureText;
  final TextInputType? keyboardType;
  final TextCapitalization textCapitalization;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    OutlineInputBorder border([Color? color, double width = 1.4]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(30),
          borderSide: color == null
              ? BorderSide.none
              : BorderSide(color: color, width: width),
        );

    return TextFormField(
      controller: controller,
      validator: validator,
      onChanged: onChanged,
      obscureText: obscureText,
      keyboardType: keyboardType,
      textCapitalization: textCapitalization,
      style: GoogleFonts.inter(fontSize: 14.59, color: authDark),
      decoration: InputDecoration(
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
              child: SizedBox(
                width: 23,
                child: Center(child: SvgPicture.asset(icon)),
              ),
            ),
          ),
        ),
        suffixIconConstraints:
            const BoxConstraints(minWidth: 16, minHeight: 50),
        suffixIcon: suffix ?? const SizedBox(width: 16),
        enabledBorder: border(),
        focusedBorder: border(authBlue, 1.8),
        errorBorder: border(Colors.redAccent, 1.2),
        focusedErrorBorder: border(Colors.redAccent, 1.6),
      ),
    );
  }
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

class _LoginLink extends StatelessWidget {
  const _LoginLink();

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
