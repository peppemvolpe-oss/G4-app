import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:g4_app/screens/auth_screens.dart';
import 'package:g4_app/theme.dart';
import 'package:g4_app/widgets/g4_logo.dart';

void main() {
  testWidgets('logo G4 si disegna', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: Center(child: G4Logo()))),
    );
    expect(find.byType(G4Logo), findsOneWidget);
    expect(find.text('G4', findRichText: true), findsOneWidget);
  });

  testWidgets('chi non e approvato vede accesso e presentazione minima',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(theme: g4Theme(), home: const GateScreen()),
    );
    await tester.pump();
    expect(find.text('Giochi, amici e idee a Grotte'), findsOneWidget);
    expect(find.text('Accedi'), findsWidgets);
    expect(find.text('Richiedi accesso'), findsOneWidget);
    // Niente sezioni interne per chi non e' approvato.
    expect(find.text('Le aree di G4'), findsNothing);
    expect(find.text('Tessere da socio'), findsNothing);
  });
}
