import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:frontend/core/network/api_client.dart';
import 'package:frontend/controllers/auth_controller.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({
      'jwt_token': 'fake_valid_token',
      'current_user': jsonEncode({
        'id': 'user_123',
        'nombre': 'Juan',
        'apellido': 'Perez',
        'cedula': '1234567890',
        'rol': 'administrador',
        'tipo': 'empresa',
        'activo': true,
      }),
    });
  });

  tearDown(() {
    // Restaurar cliente por defecto
    ApiClient(client: http.Client());
  });

  group('ApiClient and 401 Unauthorized Handling Tests', () {
    test('Intercepts 401 on protected endpoints and triggers logout', () async {
      final authController = AuthController();
      await authController.init();
      expect(authController.isAuthenticated, isTrue);

      // Mock de servidor que responde 401 Unauthorized
      final mockClient = MockClient((request) async {
        return http.Response(
          jsonEncode({
            'success': false,
            'codigo': 401,
            'mensaje': 'Token inválido o expirado',
            'data': null,
          }),
          401,
          headers: {'content-type': 'application/json'},
        );
      });

      final apiClient = ApiClient(client: mockClient);

      // Petición a un endpoint protegido
      final response = await apiClient.get(
        Uri.parse('https://api.irbiscontrol.app/registros'),
      );

      expect(response.statusCode, equals(401));

      // Esperar a que handleUnauthorized procese el cierre de sesión
      await Future.delayed(const Duration(milliseconds: 50));

      // Debe haber cerrado la sesión
      expect(authController.isAuthenticated, isFalse);
      expect(authController.token, isNull);
      expect(authController.currentUser, isNull);

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('jwt_token'), isNull);
    });

    test('Does NOT trigger logout on 401 from /auth/login (bad credentials)', () async {
      final authController = AuthController();
      await authController.init();
      expect(authController.isAuthenticated, isTrue);

      final mockClient = MockClient((request) async {
        return http.Response(
          jsonEncode({
            'success': false,
            'codigo': 401,
            'mensaje': 'Credenciales inválidas',
            'data': null,
          }),
          401,
          headers: {'content-type': 'application/json'},
        );
      });

      final apiClient = ApiClient(client: mockClient);

      // Intento de login fallido con credenciales inválidas
      final response = await apiClient.post(
        Uri.parse('https://api.irbiscontrol.app/auth/login'),
        body: jsonEncode({'cedula': '123', 'password': 'wrong'}),
      );

      expect(response.statusCode, equals(401));

      await Future.delayed(const Duration(milliseconds: 50));

      // NO debe haber cerrado la sesión existente
      expect(authController.isAuthenticated, isTrue);
      expect(authController.token, equals('fake_valid_token'));
    });

    test('200 OK responses do not trigger unauthorized flow', () async {
      final authController = AuthController();
      await authController.init();
      expect(authController.isAuthenticated, isTrue);

      final mockClient = MockClient((request) async {
        return http.Response(
          jsonEncode({
            'success': true,
            'codigo': 200,
            'mensaje': 'Operación exitosa',
            'data': [],
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      });

      final apiClient = ApiClient(client: mockClient);

      final response = await apiClient.get(
        Uri.parse('https://api.irbiscontrol.app/registros'),
      );

      expect(response.statusCode, equals(200));
      expect(authController.isAuthenticated, isTrue);
    });
  });
}
