import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'interests_screen.dart';
import 'widgets/account_form.dart';
import 'widgets/auth_widgets.dart';

/// Registro de paciente, paso 1 de 2 (Figma CALMSPACE #6:2346).
/// La cuenta se crea al terminar el paso 2.
class CreateAccountScreen extends StatefulWidget {
  const CreateAccountScreen({super.key});

  @override
  State<CreateAccountScreen> createState() => _CreateAccountScreenState();
}

class _CreateAccountScreenState extends State<CreateAccountScreen> {
  final _formKey = GlobalKey<FormState>();
  final _account = AccountControllers();

  bool _terms = false;

  /// Se conserva aquí para no perderlo al volver desde el paso 2.
  final Set<String> _interests = {};

  @override
  void dispose() {
    _account.dispose();
    super.dispose();
  }

  Future<void> _continue() async {
    if (!_formKey.currentState!.validate()) return;
    if (!_terms) {
      showAuthError(context, 'Debes aceptar los Términos y Condiciones.');
      return;
    }
    FocusScope.of(context).unfocus();
    // El paso 2 devuelve un mensaje si hay que corregir datos de este paso.
    final error = await Navigator.push<String>(
      context,
      MaterialPageRoute(
        builder: (_) => InterestsScreen(
          name: _account.name.text.trim(),
          email: _account.email.text.trim(),
          password: _account.password.text.trim(),
          selected: _interests,
        ),
      ),
    );
    if (error != null && mounted) showAuthError(context, error);
  }

  @override
  Widget build(BuildContext context) {
    return AuthStepLayout(
      backgroundAsset: 'assets/images/register/fondo.svg',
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
            AccountFields(controllers: _account),
            const SizedBox(height: 27),
            TermsRow(
              accepted: _terms,
              onChanged: (value) => setState(() => _terms = value),
            ),
            const SizedBox(height: 28.8),
            AuthPrimaryButton(label: 'Continuar', onPressed: _continue),
            const SizedBox(height: 32),
            const LoginLink(),
          ],
        ),
      ),
    );
  }
}
