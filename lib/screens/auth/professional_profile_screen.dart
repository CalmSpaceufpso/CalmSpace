import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'widgets/account_form.dart';
import 'widgets/auth_widgets.dart';

/// Registro de psicólogo, paso 2 de 2.
///
/// PROVISIONAL: falta implementar el diseño "PerfilProfesional". Pide los datos
/// que ya pedía el registro (tarjeta profesional y teléfono) y crea la cuenta
/// en estado "pendiente".
///
/// Si hay que corregir datos del paso 1, se cierra devolviendo el mensaje.
class ProfessionalProfileScreen extends StatefulWidget {
  const ProfessionalProfileScreen({
    super.key,
    required this.name,
    required this.email,
    required this.password,
    required this.license,
    required this.phone,
  });

  final String name;
  final String email;

  /// Solo se usa para crear la cuenta; no se guarda en ningún sitio.
  final String password;

  /// Pertenecen al paso 1 para conservarse al volver.
  final TextEditingController license;
  final TextEditingController phone;

  @override
  State<ProfessionalProfileScreen> createState() =>
      _ProfessionalProfileScreenState();
}

class _ProfessionalProfileScreenState extends State<ProfessionalProfileScreen> {
  final _formKey = GlobalKey<FormState>();

  bool _isLoading = false;

  /// Cuenta ya creada cuyos datos aún no se han podido guardar.
  User? _createdUser;

  Future<void> _createAccount() async {
    if (_isLoading || !_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => _isLoading = true);

    try {
      // Al reintentar no se crea otra cuenta: solo se guardan los datos.
      if (_createdUser == null) {
        final cred = await FirebaseAuth.instance.createUserWithEmailAndPassword(
          email: widget.email,
          password: widget.password,
        );
        _createdUser = cred.user;
      }
      final user = _createdUser!;
      await user.updateDisplayName(widget.name);

      await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
        'name': widget.name,
        'email': user.email,
        'role': 'Psicólogo',
        // Se aprueba a mano en Firebase cambiando a 'activo'.
        'status': 'pendiente',
        'license': widget.license.text.trim(),
        'phone': widget.phone.text.trim(),
        'createdAt': FieldValue.serverTimestamp(),
      });

      // La ruta raíz ya muestra "Cuenta en revisión".
      if (mounted) Navigator.popUntil(context, (route) => route.isFirst);
    } on FirebaseException catch (e) {
      // Incluye los errores de Authentication y de Firestore.
      if (!mounted) return;
      if (_createdUser == null) {
        final stepOneError = switch (e.code) {
          'email-already-in-use' => 'Ya existe una cuenta con este correo.',
          'invalid-email' => 'El formato del correo no es válido.',
          'weak-password' => 'Contraseña muy débil (mín. 6 caracteres).',
          _ => null,
        };
        if (stepOneError != null) {
          Navigator.pop(context, stepOneError);
          return;
        }
      }
      _fail(e.code == 'network-request-failed'
          ? 'Sin conexión a internet.'
          : null);
    } catch (_) {
      if (mounted) _fail(null);
    }
  }

  void _fail(String? message) {
    setState(() => _isLoading = false);
    showAuthError(
      context,
      _createdUser != null
          ? 'Tu cuenta se creó, pero no se guardaron tus datos. '
              'Intenta de nuevo.'
          : message ?? 'Ocurrió un error inesperado.',
    );
  }

  @override
  Widget build(BuildContext context) {
    // No se puede volver mientras se crea la cuenta, ni cuando ya existe.
    return PopScope(
      canPop: !_isLoading && _createdUser == null,
      child: AuthStepLayout(
        backgroundAsset: 'assets/images/interests/fondo.svg',
        backgroundLeft: 71.04,
        backgroundWidth: 535.53,
        header: const AuthStepHeader(
          stepLabel: 'Paso 2 de 2',
          title: 'Perfil profesional',
          titleSize: 25.53,
          designTop: 52.9,
          progressOffset: 41.9,
          titleOffset: 62.9,
          height: 153.2,
          firstBarWidth: 66.56,
          secondBarWidth: 69.3,
          barGap: 11,
          secondBarActive: true,
        ),
        sheetPadding: const EdgeInsets.fromLTRB(22, 30, 22, 24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Pantalla provisional: pendiente de diseño.\n'
                'Necesitamos verificar tu identidad como profesional.',
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(
                    fontSize: 14, color: authGrey, height: 1.4),
              ),
              const SizedBox(height: 23),
              AuthField(
                controller: widget.license,
                hint: 'Número de tarjeta profesional',
                icon: const Icon(Icons.badge_outlined,
                    color: authBlue, size: 22),
                keyboardType: TextInputType.number,
                validator: (v) => (v ?? '').trim().isEmpty
                    ? 'Requerido para verificación'
                    : null,
              ),
              const SizedBox(height: 17),
              AuthField(
                controller: widget.phone,
                hint: 'Teléfono de contacto',
                icon: const Icon(Icons.phone_iphone_rounded,
                    color: authBlue, size: 22),
                keyboardType: TextInputType.phone,
                validator: (v) => (v ?? '').trim().isEmpty
                    ? 'Requerido para verificación'
                    : null,
              ),
              const SizedBox(height: 28),
              AuthPrimaryButton(
                label: 'Crear cuenta',
                height: 53.5,
                fontSize: 18,
                isLoading: _isLoading,
                onPressed: _isLoading ? null : _createAccount,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
