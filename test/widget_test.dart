// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.


import 'package:flutter_test/flutter_test.dart';
import 'package:barberia_app/main.dart';

void main() {
  testWidgets('Level Studio app smoke test', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const LevelStudioApp());

    // Verify that our Level Studio app starts correctly
    expect(find.text('Level Studio'), findsOneWidget);
    expect(find.text('¡Bienvenido a Level Studio!'), findsOneWidget);
    
    // Verify that we have the main reservation button
    expect(find.text('Reservar Turno'), findsOneWidget);
    
    // Verify that admin access is available
    expect(find.text('Acceso Administrador'), findsOneWidget);
  });
}