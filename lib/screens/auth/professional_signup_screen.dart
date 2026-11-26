import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:google_fonts/google_fonts.dart';

import 'professional_profile_screen.dart';
import 'widgets/account_form.dart';
import 'widgets/auth_widgets.dart';

/// Registro de psicólogo, paso 1 de 2 (diseño "RegistroProfesional", #6:2566).
/// Las medidas salen de una captura del diseño y de CrearCuenta.
/// La cuenta se crea al terminar el paso 2.
class ProfessionalSignUpScreen extends StatefulWidget {
  const ProfessionalSignUpScreen({super.key});

  @override
  State<ProfessionalSignUpScreen> createState() =>
      _ProfessionalSignUpScreenState();
}

class _ProfessionalSignUpScreenState extends State<ProfessionalSignUpScreen> {
  final _formKey = GlobalKey<FormState>();
  final _account = AccountControllers();

  // Datos del paso 2: se conservan aquí para no perderlos al volver.
  final _license = TextEditingController();
  final _phone = TextEditingController();

  bool _terms = false;

  @override
  void dispose() {
    _account.dispose();
    _license.dispose();
    _phone.dispose();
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
        builder: (_) => ProfessionalProfileScreen(
          name: _account.name.text.trim(),
          email: _account.email.text.trim(),
          password: _account.password.text.trim(),
          license: _license,
          phone: _phone,
        ),
      ),
    );
    if (error != null && mounted) showAuthError(context, error);
  }

  @override
  Widget build(BuildContext context) {
    return AuthStepLayout(
      backgroundAsset: 'assets/images/interests/fondo.svg',
      backgroundLeft: 71.04,
      backgroundWidth: 535.53,
      header: const AuthStepHeader(
        stepLabel: 'Paso 1 de 2',
        title: 'Crea tu cuenta',
        titleSize: 25.53,
        designTop: 52.9,
        // La barra va donde en paciente; etiqueta y título bajan 16 px.
        progressOffset: 41.9,
        badge: _ProfessionalBadge(),
        badgeOffset: 55,
        titleOffset: 101,
        height: 170,
        firstBarWidth: 66.56,
        secondBarWidth: 69.3,
        barGap: 11,
        secondBarActive: false,
      ),
      sheetPadding: const EdgeInsets.fromLTRB(22, 30, 22, 24),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                'Únete a la red de psicólogos de CalmSpace',
                style: GoogleFonts.inter(
                    fontSize: 15.5, color: authDark, height: 1.21),
              ),
            ),
            const SizedBox(height: 23),
            AccountFields(controllers: _account, nameIconColor: authDark),
            const SizedBox(height: 18),
            const _FeaturesRow(),
            const SizedBox(height: 18),
            TermsRow(
              accepted: _terms,
              onChanged: (value) => setState(() => _terms = value),
            ),
            const SizedBox(height: 20),
            AuthPrimaryButton(
              label: 'Continuar',
              height: 53.5,
              fontSize: 18,
              onPressed: _continue,
            ),
            const SizedBox(height: 30),
            const LoginLink(),
          ],
        ),
      ),
    );
  }
}

class _ProfessionalBadge extends StatelessWidget {
  const _ProfessionalBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 34,
      padding: const EdgeInsets.symmetric(horizontal: 13),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(17),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          // El mismo estetoscopio de la Bienvenida, en blanco.
          SvgPicture.asset(
            'assets/images/welcome/icono_psicologo.svg',
            height: 20,
            colorFilter:
                const ColorFilter.mode(Colors.white, BlendMode.srcIn),
          ),
          const SizedBox(width: 6),
          Text(
            'Registro profesional',
            style: GoogleFonts.inter(
              fontSize: 13.4,
              fontWeight: FontWeight.w700,
              color: Colors.white,
              height: 1.21,
            ),
          ),
        ],
      ),
    );
  }
}

/// Fila solo informativa: no responde a toques.
class _FeaturesRow extends StatelessWidget {
  const _FeaturesRow();

  @override
  Widget build(BuildContext context) {
    const divider = SizedBox(
      width: 1,
      height: 44,
      child: ColoredBox(color: Color(0xFFD8E0EC)),
    );

    return Container(
      height: 69.5,
      decoration: BoxDecoration(
        color: const Color(0xFFEEF2F9),
        borderRadius: BorderRadius.circular(24),
      ),
      child: const Row(
        children: [
          Expanded(
            child: _Feature(
              icon: Icons.calendar_today_outlined,
              label: 'Agenda propia',
            ),
          ),
          divider,
          Expanded(
            child: _Feature(icon: Icons.forum_outlined, label: 'Chat seguro'),
          ),
          divider,
          Expanded(
            child: _Feature(
              icon: Icons.bar_chart_rounded,
              label: 'Métricas',
              highlighted: true,
            ),
          ),
        ],
      ),
    );
  }
}

class _Feature extends StatelessWidget {
  const _Feature({
    required this.icon,
    required this.label,
    this.highlighted = false,
  });

  final IconData icon;
  final String label;

  /// El diseño pone un recuadro azul claro detrás del icono de métricas.
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 28,
            height: 28,
            alignment: Alignment.center,
            decoration: highlighted
                ? BoxDecoration(
                    color: const Color(0xFFDCE8FB),
                    borderRadius: BorderRadius.circular(7),
                  )
                : null,
            child: Icon(icon, color: authBlue, size: highlighted ? 26 : 28),
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              style: GoogleFonts.inter(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: authDark,
                height: 1.21,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
