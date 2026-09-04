import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/main.dart';
import 'package:frontend/views/login_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('MyApp renders initial login screen when not authenticated', (WidgetTester tester) async {
    // Configurar SharedPreferences con valores vacíos (no autenticado)
    SharedPreferences.setMockInitialValues({});

    // Fijar resolución de prueba para evitar overflows en layouts de escritorio
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    // Debe mostrar la pantalla de Login
    expect(find.byType(LoginScreen), findsOneWidget);
  });
}
