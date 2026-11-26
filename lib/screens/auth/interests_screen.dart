import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:google_fonts/google_fonts.dart';

import 'widgets/auth_widgets.dart';

const String _assets = 'assets/images/interests';

/// Opciones en el orden del diseño: texto guardado e icono.
const List<(String, String)> _options = [
  ('Ansiedad', 'ansiedad'),
  ('Estrés', 'estres'),
  ('Depresión', 'depresion'),
  ('Autoestima', 'autoestima'),
  ('Duelo', 'duelo'),
  ('Sueño', 'sueno'),
  ('Relaciones', 'relaciones'),
  ('Bienestar general', 'bienestar'),
];

enum _Action { start, skip }

/// Registro de paciente, paso 2 de 2 (Figma CALMSPACE #6:2457).
/// Aquí se crea la cuenta con los datos del paso 1.
///
/// Si hay que corregir datos del paso 1, se cierra devolviendo el mensaje.
class InterestsScreen extends StatefulWidget {
  const InterestsScreen({
    super.key,
    required this.name,
    required this.email,
    required this.password,
    required this.selected,
  });

  final String name;
  final String email;

  /// Solo se usa para crear la cuenta; no se guarda en ningún sitio.
  final String password;

  /// Intereses marcados. Pertenece al paso 1 para conservarse al volver.
  final Set<String> selected;

  @override
  State<InterestsScreen> createState() => _InterestsScreenState();
}

class _InterestsScreenState extends State<InterestsScreen> {
  /// Acción en curso; mientras no sea nula se ignoran otros toques.
  _Action? _busy;

  /// Cuenta ya creada cuyos datos aún no se han podido guardar.
  User? _createdUser;

  void _toggle(String interest) => setState(() {
        if (!widget.selected.remove(interest)) widget.selected.add(interest);
      });

  Future<void> _createAccount(_Action action) async {
    if (_busy != null) return;
    setState(() => _busy = action);

    final interests = action == _Action.skip
        ? <String>[]
        : [
            for (final (label, _) in _options)
              if (widget.selected.contains(label)) label,
          ];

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
        'role': 'Paciente',
        'status': 'activo',
        'interests': interests,
        'createdAt': FieldValue.serverTimestamp(),
      });

      // La ruta raíz ya muestra el Home de la sesión iniciada.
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
    setState(() => _busy = null);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          _createdUser != null
              ? 'Tu cuenta se creó, pero no se guardaron tus datos. '
                  'Intenta de nuevo.'
              : message ?? 'Ocurrió un error inesperado.',
          style: GoogleFonts.inter(fontWeight: FontWeight.w500),
        ),
        backgroundColor: Colors.redAccent,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final busy = _busy != null;
    final subtitle = GoogleFonts.inter(
        fontSize: 15.48, color: authGrey, height: 19.2 / 15.48);

    // No se puede volver mientras se crea la cuenta, ni cuando ya existe.
    return PopScope(
      canPop: !busy && _createdUser == null,
      child: AuthStepLayout(
        backgroundAsset: '$_assets/fondo.svg',
        backgroundLeft: 71.04,
        backgroundWidth: 535.53,
        header: const AuthStepHeader(
          stepLabel: 'Paso 2 de 2',
          title: '¿Qué te trae por aquí?',
          titleSize: 23.68,
          designTop: 53.8,
          progressOffset: 45.5,
          titleOffset: 85.6,
          height: 159.3,
          firstBarWidth: 64.2,
          secondBarWidth: 64.2,
          barGap: 7.8,
          secondBarActive: true,
        ),
        sheetPadding: const EdgeInsets.fromLTRB(18.7, 24, 18.7, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Elige lo que más te interese.\nPersonalizaremos tu apoyo diario.',
              textAlign: TextAlign.center,
              style: subtitle,
            ),
            const SizedBox(height: 26),
            for (var i = 0; i < _options.length; i += 2) ...[
              if (i > 0) const SizedBox(height: 9.1),
              Row(
                children: [
                  Expanded(child: _card(_options[i])),
                  const SizedBox(width: 8.2),
                  Expanded(child: _card(_options[i + 1])),
                ],
              ),
            ],
            const SizedBox(height: 31),
            Text(
              'Puedes cambiar esto cuando quieras',
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                  fontSize: 12.75,
                  color: const Color(0xFF7C8AA0),
                  height: 1.21),
            ),
            const SizedBox(height: 31),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3),
              child: AuthPrimaryButton(
                label: 'Comenzar',
                height: 56.5,
                fontSize: 18.22,
                isLoading: _busy == _Action.start,
                onPressed:
                    busy ? null : () => _createAccount(_Action.start),
              ),
            ),
            const SizedBox(height: 24),
            Center(
              child: TextButton(
                onPressed: busy ? null : () => _createAccount(_Action.skip),
                style: TextButton.styleFrom(
                  foregroundColor: const Color(0xFF8A97AB),
                  disabledForegroundColor: const Color(0xFF8A97AB),
                  minimumSize: const Size(160, 40),
                ),
                child: _busy == _Action.skip
                    ? const SizedBox.square(
                        dimension: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: authBlue,
                          semanticsLabel: 'Creando tu cuenta',
                        ),
                      )
                    : Text(
                        'Omitir por ahora',
                        style: GoogleFonts.inter(fontSize: 14.57),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _card((String, String) option) {
    final (label, icon) = option;
    return _InterestCard(
      // El diseño parte "Bienestar general" en dos líneas.
      label: label.replaceFirst(' ', '\n'),
      icon: '$_assets/$icon.svg',
      selected: widget.selected.contains(label),
      onTap: _busy != null ? null : () => _toggle(label),
    );
  }
}

class _InterestCard extends StatelessWidget {
  const _InterestCard({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final String icon;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(16.4);

    return Semantics(
      button: true,
      selected: selected,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: selected ? const Color(0xFFE9F1FD) : Colors.white,
          borderRadius: radius,
          border: Border.all(
            color: selected ? authBlue : Colors.transparent,
            width: 1.14,
          ),
          boxShadow: const [
            BoxShadow(
              color: Color(0x1A1F5FE0),
              offset: Offset(0, 1.82),
              blurRadius: 9.1,
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: radius,
            child: SizedBox(
              height: 61.47, // 63.75 del diseño menos el borde
              child: Padding(
                padding: const EdgeInsets.only(left: 10.2, right: 6.8),
                child: Row(
                  children: [
                    SizedBox.square(
                      dimension: 41.9,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          SvgPicture.asset('$_assets/tile.svg'),
                          SvgPicture.asset(icon),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12.4),
                    Expanded(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          label,
                          style: GoogleFonts.inter(
                            fontSize: 13.66,
                            fontWeight: FontWeight.w700,
                            color: authDark,
                            height: 19.6 / 13.66,
                          ),
                        ),
                      ),
                    ),
                    if (selected) const AuthCheck(),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
