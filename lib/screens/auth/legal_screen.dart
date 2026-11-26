import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

enum LegalDocument {
  terms('Términos y Condiciones'),
  privacy('Política de privacidad');

  const LegalDocument(this.title);

  final String title;
}

/// PENDIENTE: texto provisional hasta tener el documento definitivo.
class LegalScreen extends StatelessWidget {
  const LegalScreen({super.key, required this.document});

  final LegalDocument document;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(backgroundColor: Colors.white),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 430),
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              Text(
                document.title,
                style: GoogleFonts.inter(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF0B1F3A),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'PENDIENTE: este es un texto provisional. El contenido '
                'definitivo de este documento aún no ha sido redactado.',
                style: GoogleFonts.inter(
                  fontSize: 15,
                  height: 1.5,
                  color: const Color(0xFF5B6B82),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
