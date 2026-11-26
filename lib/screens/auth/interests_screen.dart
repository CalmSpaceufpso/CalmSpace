import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Registro de paciente, paso 2 de 2.
///
/// PROVISIONAL: falta el diseño de Intereses. Por ahora solo permite omitirlo
/// y crear la cuenta con los datos del paso 1.
///
/// Si hay que corregir datos del paso 1, se cierra devolviendo el mensaje.
class InterestsScreen extends StatefulWidget {
  const InterestsScreen({
    super.key,
    required this.name,
    required this.email,
    required this.password,
  });

  final String name;
  final String email;
  final String password;

  @override
  State<InterestsScreen> createState() => _InterestsScreenState();
}

class _InterestsScreenState extends State<InterestsScreen> {
  static const Color _blue = Color(0xFF1F5FE0);

  bool _isLoading = false;

  Future<void> _createAccount() async {
    setState(() => _isLoading = true);
    try {
      final cred = await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: widget.email,
        password: widget.password,
      );
      await cred.user!.updateDisplayName(widget.name);

      await FirebaseFirestore.instance
          .collection('users')
          .doc(cred.user!.uid)
          .set({
        'name': widget.name,
        'email': cred.user!.email,
        'role': 'Paciente',
        'status': 'activo',
        'createdAt': FieldValue.serverTimestamp(),
      });

      // La ruta raíz ya muestra el Home de la sesión iniciada.
      if (mounted) Navigator.popUntil(context, (route) => route.isFirst);
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      final stepOneError = switch (e.code) {
        'email-already-in-use' => 'Ya existe una cuenta con este correo.',
        'invalid-email' => 'El formato del correo no es válido.',
        'weak-password' => 'Contraseña muy débil (mín. 6 caracteres).',
        _ => null,
      };
      setState(() => _isLoading = false);
      if (stepOneError != null) {
        Navigator.pop(context, stepOneError);
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Ocurrió un error inesperado.'),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    // Mientras se crea la cuenta no se puede volver atrás.
    return PopScope(
      canPop: !_isLoading,
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          backgroundColor: Colors.white,
          title: const Text('Paso 2 de 2'),
          automaticallyImplyLeading: !_isLoading,
        ),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 430),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'Intereses',
                    style: GoogleFonts.inter(
                        fontSize: 25, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Pantalla provisional: pendiente de diseño.',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.inter(
                        fontSize: 14, color: const Color(0xFF5B6B82)),
                  ),
                  const SizedBox(height: 32),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: FilledButton(
                      onPressed: _isLoading ? null : _createAccount,
                      style: FilledButton.styleFrom(backgroundColor: _blue),
                      child: _isLoading
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child:
                                  CircularProgressIndicator(strokeWidth: 2.5),
                            )
                          : const Text('Omitir y crear cuenta'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
