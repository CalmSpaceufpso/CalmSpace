import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'forgot_password_screen.dart';
import 'widgets/account_form.dart' show AuthField, showAuthError;
import 'widgets/auth_widgets.dart' show AuthPrimaryButton, authSide;
import '../../theme/calm_motion.dart';
import '../../theme/calm_theme.dart';
import '../../widgets/calm_icon.dart';
import '../../widgets/calm_logo.dart';
import '../../widgets/calm_ui.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  // ── FORM CONTROLLERS ─────────────────────────────────────────────────────
  final _formKey      = GlobalKey<FormState>();
  final _emailCtrl    = TextEditingController();
  final _passwordCtrl = TextEditingController();

  bool _isLoading = false;
  bool _obscure   = true;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);

    try {
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email:    _emailCtrl.text.trim(),
        password: _passwordCtrl.text.trim(),
      );
      // El StreamBuilder en main.dart muestra el Home en la ruta raíz;
      // se cierra el login, que está encima de la Bienvenida.
      if (mounted) Navigator.popUntil(context, (route) => route.isFirst);
    } on FirebaseAuthException catch (e) {
      _err(switch (e.code) {
        'user-not-found'         => 'Usuario no encontrado.',
        'wrong-password'         => 'Contraseña incorrecta.',
        'invalid-email'          => 'El formato del correo no es válido.',
        'too-many-requests'      => 'Demasiados intentos. Intenta más tarde.',
        'invalid-credential'     => 'Correo o contraseña incorrectos.',
        'user-disabled'          => 'Esta cuenta ha sido deshabilitada.',
        'network-request-failed' => 'Sin conexión a internet.',
        _                        => 'Error: ${e.code}',
      });
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _err(String m) {
    if (mounted) showAuthError(context, m);
  }

  void _openForgotPassword() => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) =>
              ForgotPasswordScreen(initialEmail: _emailCtrl.text.trim()),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: Colors.white,
        body: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            physics: const ClampingScrollPhysics(),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: IntrinsicHeight(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const _Hero(),
                    Expanded(
                      // La hoja monta sobre la cabecera.
                      child: Transform.translate(
                        offset: const Offset(0, -28),
                        child: Reveal(
                          distance: 56,
                          duration: const Duration(milliseconds: 560),
                          child: _sheet(authSide(constraints.maxWidth)),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _sheet(double side) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.vertical(
            top: Radius.circular(CalmRadius.sheet)),
        boxShadow: CalmShadows.card,
      ),
      padding: EdgeInsets.fromLTRB(24 + side, 28, 24 + side, 20),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Bienvenido de nuevo', style: CalmType.display),
            const SizedBox(height: CalmSpace.xs),
            Text('Inicia sesión para continuar',
                style: CalmType.body.copyWith(fontSize: 15)),
            const SizedBox(height: CalmSpace.xl),
            AuthField(
              controller: _emailCtrl,
              hint: 'Correo electrónico',
              icon: const CalmIcon('correo', size: 22),
              keyboardType: TextInputType.emailAddress,
              validator: (v) {
                if (v == null || v.trim().isEmpty) return 'Ingresa tu correo';
                if (!v.contains('@')) return 'Correo no válido';
                return null;
              },
            ),
            const SizedBox(height: CalmSpace.md),
            AuthField(
              controller: _passwordCtrl,
              hint: 'Contraseña',
              icon: const CalmIcon('candado', size: 22),
              obscureText: _obscure,
              suffix: Padding(
                padding: const EdgeInsets.only(right: 6),
                child: IconButton(
                  tooltip: _obscure
                      ? 'Mostrar contraseña'
                      : 'Ocultar contraseña',
                  // Falta un icono propio de ojo tachado.
                  icon: _obscure
                      ? const Icon(Icons.visibility_off_outlined,
                          color: CalmColors.textFaint, size: 21)
                      : const CalmIcon('ojo',
                          color: CalmColors.textFaint, size: 21),
                  onPressed: () => setState(() => _obscure = !_obscure),
                ),
              ),
              validator: (v) {
                if (v == null || v.isEmpty) return 'Ingresa tu contraseña';
                if (v.length < 6) return 'Mínimo 6 caracteres';
                return null;
              },
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: _openForgotPassword,
                child: const Text('¿Olvidaste tu contraseña?'),
              ),
            ),
            const SizedBox(height: CalmSpace.md),
            AuthPrimaryButton(
              label: 'Iniciar sesión',
              loadingLabel: 'Iniciando sesión',
              isLoading: _isLoading,
              onPressed: _isLoading ? null : _login,
            ),
            const SizedBox(height: CalmSpace.lg),
            Row(
              children: [
                const Expanded(child: Divider()),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Text('o', style: CalmType.caption),
                ),
                const Expanded(child: Divider()),
              ],
            ),
            const SizedBox(height: CalmSpace.lg),
            Pressable(
              child: FilledButton(
                // La Bienvenida (ruta raíz) permite elegir el rol.
                onPressed: () =>
                    Navigator.popUntil(context, (route) => route.isFirst),
                style: FilledButton.styleFrom(
                  backgroundColor: CalmColors.tint,
                  foregroundColor: CalmColors.primary,
                  minimumSize: const Size.fromHeight(AuthPrimaryButton.height),
                  textStyle: CalmType.heading.copyWith(fontSize: 17),
                ),
                child: const Text('Crear una cuenta'),
              ),
            ),
            const SizedBox(height: CalmSpace.xl),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const CalmIcon('candado', size: 14, active: false),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    'Tus datos están protegidos y son confidenciales',
                    style: CalmType.caption,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Cabecera de marca: el logo se dibuja sobre el azul.
class _Hero extends StatelessWidget {
  const _Hero();

  @override
  Widget build(BuildContext context) {
    return CalmHero(
      borderRadius: BorderRadius.zero,
      padding: EdgeInsets.fromLTRB(
          20, MediaQuery.paddingOf(context).top + 36, 20, 60),
      child: SizedBox(
        width: double.infinity,
        child: Column(
          children: [
            Container(
              width: 76,
              height: 76,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(CalmRadius.card),
                border: Border.all(
                    color: Colors.white.withValues(alpha: 0.35)),
              ),
              child: const CalmLogoDraw(width: 46, height: 42),
            ),
            const SizedBox(height: CalmSpace.md),
            Text('CalmSpace',
                style: CalmType.display.copyWith(color: Colors.white)),
            Text(
              'Tu espacio para sentirte mejor',
              style: CalmType.body.copyWith(color: CalmColors.onHeroSoft),
            ),
          ],
        ),
      ),
    );
  }
}
