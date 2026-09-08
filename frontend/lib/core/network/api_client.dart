import 'package:http/http.dart' as http;
import 'package:frontend/controllers/auth_controller.dart';

/// Cliente HTTP centralizado que extiende [http.BaseClient].
/// Intercepta respuestas con código 401 (Unauthorized) para cerrar la sesión
/// y forzar la redirección al Login de manera transparente.
class ApiClient extends http.BaseClient {
  static ApiClient _instance = ApiClient._internal();

  /// Permite obtener la instancia singleton o inyectar un cliente interno (útil para pruebas).
  factory ApiClient({http.Client? client}) {
    if (client != null) {
      _instance = ApiClient._internal(client: client);
    }
    return _instance;
  }

  ApiClient._internal({http.Client? client}) : _inner = client ?? http.Client();

  final http.Client _inner;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final response = await _inner.send(request);

    if (response.statusCode == 401) {
      final path = request.url.path;
      final isLoginEndpoint = path.endsWith('/auth/login') || path.endsWith('/auth/login/');

      // Si no es el endpoint de autenticación inicial, la sesión expiró o el token fue revocado
      if (!isLoginEndpoint) {
        // Disparar cierre de sesión y redirección sin bloquear el retorno de la respuesta
        AuthController().handleUnauthorized();
      }
    }

    return response;
  }
}
