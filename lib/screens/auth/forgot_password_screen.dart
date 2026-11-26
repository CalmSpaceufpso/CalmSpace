import 'dart:math' as math;

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import 'widgets/account_form.dart';
import 'widgets/auth_widgets.dart';

/// Recuperar contraseña (diseño "RecuperarContrasena").
/// Las medidas salen de una captura del diseño de 393 x 852.
class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key, this.initialEmail = ''});

  /// Correo ya escrito en el login.
  final String initialEmail;

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _email = TextEditingController(text: widget.initialEmail);

  bool _isSending = false;
  bool _sent = false;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_isSending || !_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _isSending = true;
      _sent = false;
    });

    String? error;
    try {
      await FirebaseAuth.instance
          .sendPasswordResetEmail(email: _email.text.trim());
    } on FirebaseAuthException catch (e) {
      // Una cuenta inexistente se trata como envío correcto, para no revelar
      // qué correos están registrados.
      error = switch (e.code) {
        'user-not-found' => null,
        'network-request-failed' => 'Sin conexión a internet.',
        'invalid-email' => 'El formato del correo no es válido.',
        'too-many-requests' => 'Demasiados intentos. Intenta más tarde.',
        _ => 'No se pudo enviar el correo de recuperación.',
      };
    } catch (_) {
      error = 'No se pudo enviar el correo de recuperación.';
    }

    if (!mounted) return;
    setState(() {
      _isSending = false;
      _sent = error == null;
    });
    if (error != null) showAuthError(context, error);
  }

  @override
  Widget build(BuildContext context) {
    final safe = MediaQuery.paddingOf(context);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: const Color(0xFFF8FAFD),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 430),
            child: SizedBox.expand(
              child: CustomPaint(
                painter: const _BackgroundPainter(),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    // La ilustración se reduce en pantallas bajas o estrechas
                    // y cuando el teclado quita altura.
                    final scale = math
                        .min(constraints.maxWidth / 393,
                            constraints.maxHeight / 852)
                        .clamp(0.5, 1.0);

                    return SingleChildScrollView(
                      physics: const ClampingScrollPhysics(),
                      padding: EdgeInsets.fromLTRB(
                        21.5,
                        math.max(53.6, safe.top + 8),
                        21.5,
                        24 + safe.bottom,
                      ),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Align(
                              alignment: Alignment.centerLeft,
                              child: _BackButton(),
                            ),
                            SizedBox(height: 27 * scale),
                            Center(
                              child: SizedBox(
                                width: _Illustration.size.width * scale,
                                height: _Illustration.size.height * scale,
                                child: const FittedBox(child: _Illustration()),
                              ),
                            ),
                            SizedBox(height: 38 * scale),
                            ..._content(),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _content() {
    return [
      Text(
        '¿Olvidaste tu\ncontraseña?',
        textAlign: TextAlign.center,
        style: GoogleFonts.inter(
          fontSize: 26.5,
          fontWeight: FontWeight.w700,
          color: authDark,
          height: 36.5 / 26.5,
        ),
      ),
      const SizedBox(height: 11),
      Text(
        'Ingresa tu correo y te enviaremos\nun enlace para restablecerla.',
        textAlign: TextAlign.center,
        style: GoogleFonts.inter(
            fontSize: 16.2, color: authGrey, height: 22.7 / 16.2),
      ),
      const SizedBox(height: 35),
      _emailField(),
      const SizedBox(height: 21.5),
      AuthPrimaryButton(
        label: 'Enviar enlace',
        height: 56,
        fontSize: 18.4,
        showArrow: false,
        isLoading: _isSending,
        loadingLabel: 'Enviando el enlace',
        onPressed: _isSending ? null : _send,
      ),
      const SizedBox(height: 20),
      Center(
        child: TextButton.icon(
          onPressed: () => Navigator.maybePop(context),
          style: TextButton.styleFrom(foregroundColor: authBlue),
          icon: const Icon(Icons.arrow_back_rounded, size: 20),
          label: Padding(
            padding: const EdgeInsets.only(left: 6),
            child: Text(
              'Volver a iniciar sesión',
              style: GoogleFonts.inter(
                  fontSize: 14.5, fontWeight: FontWeight.w700),
            ),
          ),
        ),
      ),
      if (_sent) ...[
        const SizedBox(height: 15),
        const _SentNotice(),
      ],
    ];
  }

  Widget _emailField() {
    OutlineInputBorder border(Color color, double width) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(30),
          borderSide: BorderSide(color: color, width: width),
        );

    return Stack(
      children: [
        // La sombra solo rodea la caja, no el mensaje de error.
        const Positioned(
          top: 0,
          left: 0,
          right: 0,
          height: 60,
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.all(Radius.circular(30)),
              boxShadow: [
                BoxShadow(
                  color: Color(0x1F1F5FE0),
                  offset: Offset(0, 3),
                  blurRadius: 14,
                ),
              ],
            ),
          ),
        ),
        TextFormField(
          controller: _email,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.send,
          autofillHints: const [AutofillHints.email],
          autocorrect: false,
          onChanged: (_) {
            if (_sent) setState(() => _sent = false);
          },
          onFieldSubmitted: (_) => _send(),
          style: GoogleFonts.inter(fontSize: 15.5, color: authDark),
          validator: (v) {
            if ((v ?? '').trim().isEmpty) return 'Requerido';
            if (!isValidEmail(v!)) return 'Correo inválido';
            return null;
          },
          decoration: authInputDecoration(
            hint: 'Correo electrónico',
            icon: const Icon(Icons.mail_outline_rounded,
                color: authBlue, size: 28),
          ).copyWith(
            hintStyle: GoogleFonts.inter(fontSize: 15.5, color: authGrey),
            fillColor: const Color(0xFFF3F7FE),
            contentPadding: const EdgeInsets.symmetric(vertical: 19),
            prefixIconConstraints:
                const BoxConstraints(minWidth: 64.5, minHeight: 60),
            prefixIcon: const Padding(
              padding: EdgeInsets.only(left: 17, right: 19.5),
              child: Icon(Icons.mail_outline_rounded,
                  color: authBlue, size: 28),
            ),
            suffixIconConstraints:
                const BoxConstraints(minWidth: 16, minHeight: 60),
            enabledBorder: border(authBlue, 1.2),
            focusedBorder: border(authBlue, 1.8),
          ),
        ),
      ],
    );
  }
}

class _BackButton extends StatelessWidget {
  const _BackButton();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Volver',
      child: Material(
        color: const Color(0xFFE5ECF8),
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: () => Navigator.maybePop(context),
          child: const SizedBox.square(
            dimension: 40,
            child: Icon(Icons.arrow_back_rounded, color: authDark, size: 22),
          ),
        ),
      ),
    );
  }
}

/// Mensaje tras el envío; es el mismo exista o no la cuenta.
class _SentNotice extends StatelessWidget {
  const _SentNotice();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.fromLTRB(28, 9, 18, 9),
        decoration: BoxDecoration(
          color: const Color(0xFFE3F6F4),
          borderRadius: BorderRadius.circular(25),
        ),
        child: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: const BoxDecoration(
                  color: Color(0xFF1BA383), shape: BoxShape.circle),
              child: const Icon(Icons.check_rounded,
                  color: Colors.white, size: 22),
            ),
            const SizedBox(width: 17),
            Expanded(
              child: Text(
                'Si el correo está registrado, recibirás el enlace en unos '
                'minutos',
                style: GoogleFonts.inter(
                  fontSize: 14,
                  color: const Color(0xFF17806A),
                  height: 1.3,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Candado con sobre, check y destellos. Dibujado a 205 x 181 y escalado por
/// quien lo usa.
class _Illustration extends StatelessWidget {
  const _Illustration();

  static const Size size = Size(205, 181);

  @override
  Widget build(BuildContext context) {
    Widget tile(double side, double radius, IconData icon, double iconSize) =>
        Container(
          width: side,
          height: side,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(radius),
            boxShadow: const [_shadow],
          ),
          child: Icon(icon, color: authBlue, size: iconSize),
        );

    return ExcludeSemantics(
      child: SizedBox.fromSize(
        size: size,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            const Positioned(
              left: 0,
              top: 0,
              width: 205,
              height: 178,
              child: DecoratedBox(
                decoration: ShapeDecoration(
                  color: Color(0x261F5FE0),
                  shape: OvalBorder(),
                ),
              ),
            ),
            Positioned(
              left: 46,
              top: 26.5,
              child: Container(
                width: 120,
                height: 120,
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  boxShadow: [_shadow],
                ),
                child: const Icon(Icons.lock_outline_rounded,
                    color: authBlue, size: 72),
              ),
            ),
            Positioned(
              left: 2.6,
              top: 9.5,
              child: tile(56.5, 17, Icons.mail_outline_rounded, 47),
            ),
            Positioned(
              left: 151.6,
              top: 114.5,
              child: tile(48, 15, Icons.check_rounded, 42),
            ),
            const Positioned.fill(
              child: CustomPaint(painter: _SparksPainter()),
            ),
          ],
        ),
      ),
    );
  }

  static const BoxShadow _shadow = BoxShadow(
    color: Color(0x261F5FE0),
    offset: Offset(0, 5),
    blurRadius: 16,
  );
}

class _SparksPainter extends CustomPainter {
  const _SparksPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF7FA6EE)
      ..strokeWidth = 2.8
      ..strokeCap = StrokeCap.round;

    canvas
      ..drawLine(const Offset(166.2, 14), const Offset(170, 29), paint)
      ..drawLine(const Offset(176.4, 33), const Offset(192.5, 23.5), paint)
      ..drawLine(const Offset(179.4, 48), const Offset(197.2, 50.7), paint);
  }

  @override
  bool shouldRepaint(_SparksPainter oldDelegate) => false;
}

/// Fondo claro con una onda y un resplandor azul arriba a la derecha.
class _BackgroundPainter extends CustomPainter {
  const _BackgroundPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / 393;
    final height = math.max(size.height / scale, 852.0);

    canvas
      ..save()
      ..clipRect(Offset.zero & size)
      ..scale(scale);

    canvas.drawRect(
      Rect.fromLTWH(0, 0, 393, height),
      Paint()..color = const Color(0xFFF0F5FE),
    );

    const center = Offset(346, 79);
    canvas.drawCircle(
      center,
      108,
      Paint()
        ..shader = const RadialGradient(
          colors: [Color(0xE68FBBFF), Color(0x008FBBFF)],
        ).createShader(Rect.fromCircle(center: center, radius: 108)),
    );

    canvas.drawPath(
      Path()
        ..moveTo(0, 199)
        ..cubicTo(60, 195, 140, 215, 205, 245)
        ..cubicTo(150, 268, 70, 285, 0, 319)
        ..close(),
      Paint()..color = const Color(0xFFE5ECF8),
    );

    canvas.drawPath(
      Path()
        ..moveTo(0, 319)
        ..cubicTo(35, 301, 75, 294, 130, 293)
        ..cubicTo(215, 290, 285, 294, 393, 264)
        ..lineTo(393, height)
        ..lineTo(0, height)
        ..close(),
      Paint()..color = const Color(0xFFF8FAFD),
    );

    canvas.restore();
  }

  @override
  bool shouldRepaint(_BackgroundPainter oldDelegate) => false;
}
