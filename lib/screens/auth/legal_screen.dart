import 'package:flutter/material.dart';

import '../../theme/calm_theme.dart';
import '../../widgets/calm_ui.dart';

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
    final side = calmSide(context);

    return Scaffold(
      backgroundColor: CalmColors.background,
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: EdgeInsets.fromLTRB(side, CalmSpace.md, side, CalmSpace.xl),
          children: [
            CalmHeader(eyebrow: 'Documento', title: document.title),
            const SizedBox(height: CalmSpace.lg),
            Container(
              padding: const EdgeInsets.all(CalmSpace.lg),
              decoration: calmCardDecoration,
              child: Text(
                'PENDIENTE: este es un texto provisional. El contenido '
                'definitivo de este documento aún no ha sido redactado.',
                style: CalmType.body.copyWith(fontSize: 15, height: 1.5),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
