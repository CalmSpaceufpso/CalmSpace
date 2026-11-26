import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_fonts/google_fonts.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  // ── PALETA DE COLORES EXACTA (FIGMA CALMSPACE #6:2273) ───────────────────
  static const Color _primaryBlue   = Color(0xFF1F5FE0);
  static const Color _titleDark     = Color(0xFF0B1F3A);
  static const Color _subtitleGrey  = Color(0xFF5B6B82);
  static const Color _mutedGrey     = Color(0xFF8A97AB);
  static const Color _inputBorder   = Color(0xFF236BEE);
  static const Color _passBg        = Color(0xFFF1F4FA);
  static const Color _softBlueBtn   = Color(0xFFEEF4FF);
  static const Color _dividerColor  = Color(0xFFE2E8F0);

  // ── LOGO OFICIAL CALMSPACE ───────────────────────────────────────────────
  static const String _logoUrl = 'https://i.postimg.cc/J0ZrpGBD/LOGO-CALMSPACE-WHITE.png';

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

  void _err(String m) => ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(m, style: GoogleFonts.inter(fontWeight: FontWeight.w500)),
      backgroundColor: Colors.redAccent,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ),
  );

  void _showForgotPasswordDialog() {
    final resetEmailCtrl = TextEditingController(text: _emailCtrl.text.trim());
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'Recuperar contraseña',
          style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 18, color: _titleDark),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Ingresa tu correo para recibir un enlace de restablecimiento:',
              style: GoogleFonts.inter(fontSize: 13, color: _subtitleGrey),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: resetEmailCtrl,
              keyboardType: TextInputType.emailAddress,
              style: GoogleFonts.inter(fontSize: 14, color: _titleDark),
              decoration: InputDecoration(
                hintText: 'correo@ejemplo.com',
                hintStyle: GoogleFonts.inter(fontSize: 14, color: _mutedGrey),
                prefixIcon: const Icon(Icons.mail_outline_rounded, color: _primaryBlue, size: 20),
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Cancelar', style: GoogleFonts.inter(color: _subtitleGrey)),
          ),
          ElevatedButton(
            onPressed: () async {
              final email = resetEmailCtrl.text.trim();
              if (email.isEmpty || !email.contains('@')) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Ingresa un correo válido')),
                );
                return;
              }
              Navigator.pop(ctx);
              try {
                await FirebaseAuth.instance.sendPasswordResetEmail(email: email);
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Enlace enviado a $email'),
                      backgroundColor: const Color(0xFF10B981),
                    ),
                  );
                }
              } catch (_) {
                if (mounted) _err('No se pudo enviar el correo de recuperación.');
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: _primaryBlue,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: Text('Enviar', style: GoogleFonts.inter(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 430),
          child: LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                physics: const ClampingScrollPhysics(),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight),
                  child: IntrinsicHeight(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // ── ENCABEZADO AZUL GRADIENTE FIGMA (304px) ───────────
                        Container(
                          width: double.infinity,
                          height: 304,
                          decoration: const BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Color(0xFF0A2E8A),
                                Color(0xFF1F57D6),
                                Color(0xFF2268EC),
                                Color(0xFF2A6FF0),
                              ],
                              stops: [0.0, 0.35, 0.70, 1.0],
                            ),
                          ),
                          child: Stack(
                            clipBehavior: Clip.none,
                            children: [
                              // Glow radial superior izquierdo
                              Positioned(
                                top: 40,
                                left: -30,
                                child: Container(
                                  width: 140,
                                  height: 140,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    gradient: RadialGradient(
                                      colors: [
                                        const Color(0xFF33C3FF).withOpacity(0.70),
                                        const Color(0xFF33C3FF).withOpacity(0.0),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                              // Círculos y arcos decorativos derechos
                              Positioned(
                                top: 55,
                                right: -40,
                                child: Container(
                                  width: 170,
                                  height: 170,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: const Color(0xFF9DB8FF).withOpacity(0.32),
                                  ),
                                ),
                              ),
                              Positioned(
                                top: 10,
                                right: -15,
                                child: Container(
                                  width: 125,
                                  height: 125,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: const Color(0xFF4C86F5).withOpacity(0.28),
                                  ),
                                ),
                              ),

                              // Contenido centrado del encabezado
                              SafeArea(
                                bottom: false,
                                child: Center(
                                  child: Padding(
                                    padding: const EdgeInsets.only(top: 10, bottom: 24),
                                    child: Column(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        // Squircle con el logo blanco de CalmSpace
                                        Container(
                                          width: 74,
                                          height: 72,
                                          decoration: BoxDecoration(
                                            color: Colors.white.withOpacity(0.18),
                                            borderRadius: BorderRadius.circular(22),
                                            border: Border.all(
                                              color: Colors.white.withOpacity(0.35),
                                              width: 1.0,
                                            ),
                                            boxShadow: [
                                              BoxShadow(
                                                color: Colors.black.withOpacity(0.08),
                                                blurRadius: 16,
                                                offset: const Offset(0, 4),
                                              ),
                                            ],
                                          ),
                                          child: Center(
                                            child: Padding(
                                              padding: const EdgeInsets.all(12.0),
                                              child: Image.network(
                                                _logoUrl,
                                                fit: BoxFit.contain,
                                                errorBuilder: (_, __, ___) => const Icon(
                                                  Icons.spa_rounded,
                                                  color: Colors.white,
                                                  size: 38,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(height: 10),
                                        // Nombre de la marca
                                        Text(
                                          'CalmSpace',
                                          style: GoogleFonts.inter(
                                            fontSize: 25.5,
                                            fontWeight: FontWeight.w800,
                                            color: Colors.white,
                                            letterSpacing: -0.5,
                                          ),
                                        ),
                                        const SizedBox(height: 3),
                                        // Eslogan oficial
                                        Text(
                                          'Tu espacio para sentirte mejor',
                                          style: GoogleFonts.inter(
                                            fontSize: 13.6,
                                            fontWeight: FontWeight.w400,
                                            color: Colors.white.withOpacity(0.88),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),

                        // ── HOJA BLANCA PRINCIPAL (HOJA_INICIO) ───────────────
                        Expanded(
                          child: Transform.translate(
                            offset: const Offset(0, -22),
                            child: Container(
                              width: double.infinity,
                              decoration: const BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.vertical(top: Radius.circular(36)),
                                boxShadow: [
                                  BoxShadow(
                                    color: Color(0x180B1F3A),
                                    blurRadius: 24,
                                    offset: Offset(0, -8),
                                  ),
                                ],
                              ),
                              padding: const EdgeInsets.fromLTRB(26, 28, 26, 32),
                              child: Form(
                                key: _formKey,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    // Título
                                    Text(
                                      'Bienvenido de nuevo',
                                      style: GoogleFonts.inter(
                                        fontSize: 25.5,
                                        fontWeight: FontWeight.w800,
                                        color: _titleDark,
                                        letterSpacing: -0.5,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    // Subtítulo
                                    Text(
                                      'Inicia sesión para continuar',
                                      style: GoogleFonts.inter(
                                        fontSize: 15.5,
                                        color: _subtitleGrey,
                                        fontWeight: FontWeight.w400,
                                      ),
                                    ),
                                    const SizedBox(height: 24),

                                    // Campo Correo electrónico (Borde azul activo)
                                    TextFormField(
                                      controller: _emailCtrl,
                                      keyboardType: TextInputType.emailAddress,
                                      style: GoogleFonts.inter(fontSize: 14.5, color: _titleDark),
                                      decoration: InputDecoration(
                                        visualDensity: VisualDensity.standard,
                                        hintText: 'Correo electrónico',
                                        hintStyle: GoogleFonts.inter(color: _subtitleGrey, fontSize: 14.5),
                                        prefixIcon: const Padding(
                                          padding: EdgeInsets.only(left: 16, right: 12),
                                          child: Icon(Icons.mail_outline_rounded, color: _primaryBlue, size: 21),
                                        ),
                                        filled: true,
                                        fillColor: Colors.white,
                                        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                                        enabledBorder: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(30),
                                          borderSide: const BorderSide(color: _inputBorder, width: 1.4),
                                        ),
                                        focusedBorder: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(30),
                                          borderSide: const BorderSide(color: _primaryBlue, width: 2.0),
                                        ),
                                        errorBorder: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(30),
                                          borderSide: const BorderSide(color: Colors.redAccent, width: 1.2),
                                        ),
                                        focusedErrorBorder: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(30),
                                          borderSide: const BorderSide(color: Colors.redAccent, width: 1.6),
                                        ),
                                      ),
                                      validator: (v) {
                                        if (v == null || v.trim().isEmpty) return 'Ingresa tu correo';
                                        if (!v.contains('@')) return 'Correo no válido';
                                        return null;
                                      },
                                    ),

                                    const SizedBox(height: 15),

                                    // Campo Contraseña (Fondo suave sin borde)
                                    TextFormField(
                                      controller: _passwordCtrl,
                                      obscureText: _obscure,
                                      style: GoogleFonts.inter(fontSize: 14.5, color: _titleDark),
                                      decoration: InputDecoration(
                                        visualDensity: VisualDensity.standard,
                                        hintText: 'Contraseña',
                                        hintStyle: GoogleFonts.inter(color: _mutedGrey, fontSize: 14.5),
                                        prefixIcon: const Padding(
                                          padding: EdgeInsets.only(left: 16, right: 12),
                                          child: Icon(Icons.lock_outline_rounded, color: _mutedGrey, size: 21),
                                        ),
                                        suffixIcon: Padding(
                                          padding: const EdgeInsets.only(right: 6),
                                          child: IconButton(
                                            icon: Icon(
                                              _obscure ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                                              color: _mutedGrey,
                                              size: 20,
                                            ),
                                            onPressed: () => setState(() => _obscure = !_obscure),
                                          ),
                                        ),
                                        filled: true,
                                        fillColor: _passBg,
                                        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                                        enabledBorder: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(30),
                                          borderSide: BorderSide.none,
                                        ),
                                        focusedBorder: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(30),
                                          borderSide: const BorderSide(color: _primaryBlue, width: 1.8),
                                        ),
                                        errorBorder: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(30),
                                          borderSide: const BorderSide(color: Colors.redAccent, width: 1.2),
                                        ),
                                        focusedErrorBorder: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(30),
                                          borderSide: const BorderSide(color: Colors.redAccent, width: 1.6),
                                        ),
                                      ),
                                      validator: (v) {
                                        if (v == null || v.isEmpty) return 'Ingresa tu contraseña';
                                        if (v.length < 6) return 'Mínimo 6 caracteres';
                                        return null;
                                      },
                                    ),

                                    const SizedBox(height: 12),

                                    // ¿Olvidaste tu contraseña? (Alineado derecha en azul)
                                    Align(
                                      alignment: Alignment.centerRight,
                                      child: GestureDetector(
                                        onTap: _showForgotPasswordDialog,
                                        child: Text(
                                          '¿Olvidaste tu contraseña?',
                                          style: GoogleFonts.inter(
                                            color: _primaryBlue,
                                            fontWeight: FontWeight.w700,
                                            fontSize: 12.8,
                                          ),
                                        ),
                                      ),
                                    ),

                                    const SizedBox(height: 24),

                                    // Botón Iniciar sesión (Azul con flecha derecha)
                                    SizedBox(
                                      width: double.infinity,
                                      height: 54,
                                      child: Container(
                                        decoration: BoxDecoration(
                                          borderRadius: BorderRadius.circular(30),
                                          boxShadow: [
                                            BoxShadow(
                                              color: _primaryBlue.withOpacity(0.35),
                                              blurRadius: 18,
                                              offset: const Offset(0, 8),
                                            ),
                                          ],
                                        ),
                                        child: ElevatedButton(
                                          onPressed: _isLoading ? null : _login,
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: _primaryBlue,
                                            elevation: 0,
                                            shape: RoundedRectangleBorder(
                                              borderRadius: BorderRadius.circular(30),
                                            ),
                                          ),
                                          child: _isLoading
                                              ? const SizedBox(
                                                  width: 22,
                                                  height: 22,
                                                  child: CircularProgressIndicator(
                                                    strokeWidth: 2.5,
                                                    color: Colors.white,
                                                  ),
                                                )
                                              : Row(
                                                  mainAxisAlignment: MainAxisAlignment.center,
                                                  children: [
                                                    Text(
                                                      'Iniciar sesión',
                                                      style: GoogleFonts.inter(
                                                        fontSize: 17.3,
                                                        fontWeight: FontWeight.w700,
                                                        color: Colors.white,
                                                      ),
                                                    ),
                                                    const SizedBox(width: 8),
                                                    const Icon(
                                                      Icons.arrow_forward_rounded,
                                                      color: Colors.white,
                                                      size: 20,
                                                    ),
                                                  ],
                                                ),
                                        ),
                                      ),
                                    ),

                                    const SizedBox(height: 20),

                                    // Separador con "o"
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Container(
                                            height: 1,
                                            color: _dividerColor,
                                          ),
                                        ),
                                        Padding(
                                          padding: const EdgeInsets.symmetric(horizontal: 16),
                                          child: Text(
                                            'o',
                                            style: GoogleFonts.inter(
                                              color: _mutedGrey,
                                              fontSize: 13.6,
                                              fontWeight: FontWeight.normal,
                                            ),
                                          ),
                                        ),
                                        Expanded(
                                          child: Container(
                                            height: 1,
                                            color: _dividerColor,
                                          ),
                                        ),
                                      ],
                                    ),

                                    const SizedBox(height: 20),

                                    // Botón Crear una cuenta (Azul pastel suave)
                                    SizedBox(
                                      width: double.infinity,
                                      height: 54,
                                      child: ElevatedButton(
                                        // La Bienvenida (ruta raíz) permite elegir el rol.
                                        onPressed: () => Navigator.popUntil(context, (route) => route.isFirst),
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: _softBlueBtn,
                                          elevation: 0,
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(30),
                                          ),
                                        ),
                                        child: Text(
                                          'Crear una cuenta',
                                          style: GoogleFonts.inter(
                                            fontSize: 17.3,
                                            fontWeight: FontWeight.w700,
                                            color: _primaryBlue,
                                          ),
                                        ),
                                      ),
                                    ),

                                    const SizedBox(height: 28),

                                    // Footer de Privacidad y Confidencialidad
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        const Icon(Icons.lock_outline_rounded, size: 14, color: _mutedGrey),
                                        const SizedBox(width: 6),
                                        Text(
                                          'Tus datos están protegidos y son confidenciales',
                                          style: GoogleFonts.inter(
                                            fontSize: 11.8,
                                            color: _mutedGrey,
                                            fontWeight: FontWeight.w400,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 16),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
