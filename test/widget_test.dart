import 'package:calm_space/screens/availability/manage_availability_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'HU-05 muestra gestion de horarios y valida seleccion requerida',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: ManageAvailabilityScreen(firestoreReady: false),
        ),
      );

      expect(find.text('Mis horarios'), findsOneWidget);
      expect(find.text('Lunes'), findsOneWidget);
      expect(find.text('Duración de la sesión'), findsOneWidget);

      final save = find.text('Guardar horarios');
      await tester.ensureVisible(save);
      await tester.pumpAndSettle();
      await tester.tap(save);
      await tester.pump();

      expect(
        find.text('Selecciona al menos un horario disponible.'),
        findsOneWidget,
      );
    },
  );
}
