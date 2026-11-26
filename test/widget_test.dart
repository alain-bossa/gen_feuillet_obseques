import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:feuillet_obseques/main.dart';

void main() {
  testWidgets('Affiche le formulaire et permet de saisir les informations',
          (WidgetTester tester) async {
        // Charge l'application principale
        await tester.pumpWidget(const FeuilletObsequesApp());

        // Vérifie la présence du titre et des champs principaux
        expect(
          find.text('Feuillet Obsèques - Paroisse St Joseph des Jalles'),
          findsOneWidget,
        );
        expect(find.widgetWithText(TextField, 'Prénom'), findsOneWidget);
        expect(find.widgetWithText(TextField, 'NOM'), findsOneWidget);
        expect(find.widgetWithText(TextField, 'Date'), findsOneWidget);
        expect(find.text('Générer le feuillet'), findsOneWidget);

        // Saisit un prénom et un nom dans les champs correspondants
        await tester.enterText(find.widgetWithText(TextField, 'Prénom'), 'Gabriel');
        await tester.enterText(find.widgetWithText(TextField, 'NOM'), 'Attal');
        await tester.pump();

        expect(find.text('Gabriel'), findsOneWidget);
        expect(find.text('Attal'), findsOneWidget);
      });
}