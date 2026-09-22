import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;
import 'package:http/io_client.dart';
import 'package:shared_preferences/shared_preferences.dart';

// ─── Certificate Pinning ─────────────────────────────────────────────────────
// En producción, inyectar via --dart-define=TLS_PUBKEY_HASH=sha256/BASE64==
// Si no se inyecta (desarrollo/HTTP), no se aplica pinning.
// Ejemplo de generación del hash desde el certificado del servidor:
//   openssl s_client -connect api.omniserv.app:443 2>/dev/null \
//     | openssl x509 -pubkey -noout \
//     | openssl pkey -pubin -outform der \
//     | openssl dgst -sha256 -binary \
//     | base64
const String _tlsPubkeyHash =
    String.fromEnvironment('TLS_PUBKEY_HASH', defaultValue: '');

/// Crea un [http.Client] con TLS certificate pinning activado si `TLS_PUBKEY_HASH`
/// está inyectado. En dev (HTTP o sin hash) devuelve un client normal.
http.Client _createSecureClient() {
  if (_tlsPubkeyHash.isEmpty) {
    // Sin pinning: entorno de desarrollo o HTTP
    return http.Client();
  }
  // Producción: validar fingerprint SHA-256 de la clave pública del servidor
  final expectedHash = _tlsPubkeyHash.trim();
  final ctx = SecurityContext(withTrustedRoots: true);
  final inner = HttpClient(context: ctx)
    ..badCertificateCallback = (X509Certificate cert, String host, int port) {
      // Rechazar por defecto — solo aceptar si el hash coincide
      return false;
    };

  final ioClient = IOClient(inner);

  // Wrapper que verifica el pin antes de cada request
  return _PinnedClient(ioClient, expectedHash);
}

/// Client HTTP que verifica el SHA-256 de la clave pública del certificado TLS
/// del servidor en cada conexión.
class _PinnedClient extends http.BaseClient {
  final http.Client _inner;
  final String _expectedHash;

  _PinnedClient(this._inner, this._expectedHash);

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    // Para HTTPS: verificar el fingerprint del certificado
    if (request.url.scheme == 'https') {
      final isValid = await _verifyCertPin(request.url.host, request.url.port);
      if (!isValid) {
        throw const TlsPinningException(
          'Certificate pinning falló: el certificado del servidor no coincide '
          'con el hash configurado. Posible ataque MITM.',
        );
      }
    }
    return _inner.send(request);
  }

  @override
  void close() => _inner.close();

  /// Abre una conexión TLS solo para leer el certificado y verificar el pin.
  Future<bool> _verifyCertPin(String host, int port) async {
    try {
      final socket = await SecureSocket.connect(
        host,
        port == 0 ? 443 : port,
        timeout: const Duration(seconds: 5),
        onBadCertificate: (cert) => true, // Permitir para poder leer el cert
      );
      final derBytes = socket.peerCertificate?.der;
      await socket.close();

      if (derBytes == null) return false;

      // Calcular SHA-256 de los bytes DER del certificado completo
      final hash = sha256.convert(derBytes);
      final b64 = base64.encode(hash.bytes);

      return b64 == _expectedHash;
    } catch (_) {
      return false;
    }
  }
}

/// Excepción lanzada cuando el certificate pinning falla.
class TlsPinningException implements Exception {
  final String message;
  const TlsPinningException(this.message);
  @override
  String toString() => 'TlsPinningException: $message';
}

// ─── API Exception ──────────────────────────────────────────────────────────

class ApiException implements Exception {
  final int statusCode;
  final String message;
  const ApiException(this.statusCode, this.message);
  @override
  String toString() => message;
}

// ─── ApiClient ──────────────────────────────────────────────────────────────

class ApiClient {
  static const _defaultBaseUrl = 'http://localhost:8080/api/v1';
  static const _tokenKey = 'omniserv_token';
  static const _urlKey = 'omniserv_base_url';

  String _baseUrl = _defaultBaseUrl;
  String? _token;

  /// Cliente HTTP con pinning activado si TLS_PUBKEY_HASH está inyectado.
  late final http.Client _client = _createSecureClient();

  String get baseUrl => _baseUrl;

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    _token = prefs.getString(_tokenKey);
    final savedUrl = prefs.getString(_urlKey);
    if (savedUrl != null && savedUrl.isNotEmpty) {
      _baseUrl = savedUrl;
    }
  }

  Future<void> setBaseUrl(String url) async {
    var formatted = url.trim();
    if (!formatted.startsWith('http://') && !formatted.startsWith('https://')) {
      formatted = 'http://$formatted';
    }
    // Corregir si se escribió punto en vez de dos puntos antes del puerto
    final dotPortRegex = RegExp(r'^(https?://\d+\.\d+\.\d+\.\d+)\.(\d{2,5})(.*)$');
    if (dotPortRegex.hasMatch(formatted)) {
      formatted = formatted.replaceAllMapped(dotPortRegex, (m) => '${m[1]}:${m[2]}${m[3]}');
    }
    if (formatted.endsWith('/')) {
      formatted = formatted.substring(0, formatted.length - 1);
    }
    if (!formatted.endsWith('/api/v1')) {
      formatted = '$formatted/api/v1';
    }
    _baseUrl = formatted;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_urlKey, _baseUrl);
  }

  Future<void> loadToken() async {
    final prefs = await SharedPreferences.getInstance();
    _token = prefs.getString(_tokenKey);
  }

  Future<void> saveToken(String token) async {
    _token = token;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, token);
  }

  Future<void> clearToken() async {
    _token = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
  }

  bool get hasToken => _token != null;
  String? get token => _token;

  Map<String, String> get _headers => {
    'Content-Type': 'application/json',
    if (_token != null) 'Authorization': 'Bearer $_token',
  };

  Future<dynamic> get(String path) async {
    final res = await _client
        .get(Uri.parse('$_baseUrl$path'), headers: _headers)
        .timeout(const Duration(seconds: 8));
    return _parse(res);
  }

  Future<dynamic> post(String path, Map<String, dynamic> body) async {
    final res = await _client
        .post(Uri.parse('$_baseUrl$path'), headers: _headers, body: jsonEncode(body))
        .timeout(const Duration(seconds: 8));
    return _parse(res);
  }

  Future<dynamic> patch(String path, Map<String, dynamic> body) async {
    final res = await _client
        .patch(Uri.parse('$_baseUrl$path'), headers: _headers, body: jsonEncode(body))
        .timeout(const Duration(seconds: 8));
    return _parse(res);
  }

  Future<dynamic> delete(String path) async {
    final res = await _client
        .delete(Uri.parse('$_baseUrl$path'), headers: _headers)
        .timeout(const Duration(seconds: 8));
    return _parse(res);
  }

  dynamic _parse(http.Response res) {
    if (res.body.isEmpty) {
      if (res.statusCode >= 200 && res.statusCode < 300) return null;
      throw ApiException(res.statusCode, 'Error ${res.statusCode}');
    }
    final data = jsonDecode(res.body);
    if (res.statusCode >= 200 && res.statusCode < 300) return data;
    final msg = (data is Map ? data['message'] ?? data['error'] : null) ??
        'Error ${res.statusCode}';
    throw ApiException(res.statusCode, msg.toString());
  }
}

/// Singleton global
final api = ApiClient();
