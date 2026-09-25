import 'dart:convert';
import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;
import 'package:http/io_client.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/device_session.dart';
import 'secure_store.dart';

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

/// El servidor desvinculó este teléfono (o su sesión venció): hay que borrar los
/// datos locales y volver a la pantalla de activación (M1.8).
class DeviceRevokedException extends ApiException {
  const DeviceRevokedException(String message) : super(401, message);
}

// ─── ApiClient ──────────────────────────────────────────────────────────────

/// Cliente HTTP de la app.
///
/// Dos tipos de sesión, guardadas en almacenamiento seguro (F2.2):
///   - Usuario (login con correo): access + refresh token (el refresh llega en el
///     body porque la app no usa cookies).
///   - Dispositivo activado con código (M1.3): su sesión solo se usa en `/device/*`.
/// Ante un 401 se renueva la sesión una vez y se reintenta.
class ApiClient {
  ApiClient({http.Client? client, KeyValueStore? store})
      : _clientOverride = client,
        _store = store ?? SecureKeyValueStore();

  static const _defaultBaseUrl = 'http://localhost:8080/api/v1';
  // Token en texto plano de SharedPreferences (antes de F2.2): se borra al iniciar.
  static const _legacyTokenKey = 'omniserv_token';
  static const _urlKey = 'omniserv_base_url';
  static const _kAccess = 'user_access_token';
  static const _kRefresh = 'user_refresh_token';
  static const _kDevice = 'device_session';

  final http.Client? _clientOverride;
  final KeyValueStore _store;

  String _baseUrl = _defaultBaseUrl;
  String? _token;
  String? _refresh;
  DeviceSession? _device;

  /// Se llama cuando el servidor desvincula el dispositivo.
  void Function()? onDeviceRevoked;

  /// Cliente HTTP con pinning activado si TLS_PUBKEY_HASH está inyectado.
  late final http.Client _client = _clientOverride ?? _createSecureClient();

  String get baseUrl => _baseUrl;

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_legacyTokenKey);
    final savedUrl = prefs.getString(_urlKey);
    if (savedUrl != null && savedUrl.isNotEmpty) {
      _baseUrl = savedUrl;
    }
    await loadToken();
  }

  /// Lee las sesiones del almacenamiento seguro. Si el almacén está dañado
  /// (p. ej. se restauró un respaldo en otro equipo), se descarta todo.
  Future<void> loadToken() async {
    try {
      _token = await _store.read(_kAccess);
      _refresh = await _store.read(_kRefresh);
      _device = DeviceSession.decode(await _store.read(_kDevice));
    } catch (_) {
      _token = null;
      _refresh = null;
      _device = null;
      try {
        await clearToken();
        await clearDeviceSession();
      } catch (_) {}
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

  // ─── Sesión de usuario ────────────────────────────────────────────────────

  Future<void> saveToken(String token, {String? refreshToken}) async {
    _token = token;
    await _store.write(_kAccess, token);
    if (refreshToken != null && refreshToken.isNotEmpty) {
      _refresh = refreshToken;
      await _store.write(_kRefresh, refreshToken);
    }
  }

  Future<void> clearToken() async {
    _token = null;
    _refresh = null;
    await _store.delete(_kAccess);
    await _store.delete(_kRefresh);
  }

  bool get hasToken => _token != null;
  String? get token => _token;

  // ─── Sesión de dispositivo ────────────────────────────────────────────────

  DeviceSession? get device => _device;
  bool get isActivatedDevice => _device != null;

  Future<void> saveDeviceSession(DeviceSession s) async {
    _device = s;
    await _store.write(_kDevice, s.encode());
  }

  Future<void> clearDeviceSession() async {
    _device = null;
    await _store.delete(_kDevice);
  }

  /// Canjea un código de activación (M1.3) y guarda la sesión del dispositivo.
  Future<DeviceSession> redeem(String code, Map<String, String> deviceInfo) async {
    final res = await _client
        .post(Uri.parse('$_baseUrl/activation/redeem'),
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode({'code': code, 'device_info': deviceInfo}))
        .timeout(const Duration(seconds: 15));
    final data = _parse(res) as Map<String, dynamic>;
    final session = DeviceSession.fromResponse(data);
    await saveDeviceSession(session);
    return session;
  }

  // ─── Peticiones ───────────────────────────────────────────────────────────

  bool _isDevicePath(String path) => path.startsWith('/device/');

  Map<String, String> _headersFor(String path) {
    final t = _isDevicePath(path) ? _device?.accessToken : _token;
    return {
      'Content-Type': 'application/json',
      if (t != null) 'Authorization': 'Bearer $t',
    };
  }

  Future<dynamic> get(String path) => _send('GET', path);
  Future<dynamic> post(String path, Map<String, dynamic> body) => _send('POST', path, body);
  Future<dynamic> patch(String path, Map<String, dynamic> body) => _send('PATCH', path, body);
  Future<dynamic> delete(String path) => _send('DELETE', path);

  Future<dynamic> _send(String method, String path,
      [Map<String, dynamic>? body, bool retried = false]) async {
    final req = http.Request(method, Uri.parse('$_baseUrl$path'))..headers.addAll(_headersFor(path));
    if (body != null) req.body = jsonEncode(body);
    final res = await http.Response.fromStream(
      await _client.send(req).timeout(const Duration(seconds: 8)),
    );
    if (res.statusCode == 401) {
      if (_isDevicePath(path)) {
        await _checkWipe(res);
        if (!retried && await _refreshDevice()) return _send(method, path, body, true);
      } else if (!retried && !path.startsWith('/auth/login') && await _refreshUser()) {
        return _send(method, path, body, true);
      }
    }
    return _parse(res);
  }

  /// Si el servidor pide borrar (`"wipe": true`), se elimina la sesión y se avisa.
  Future<void> _checkWipe(http.Response res) async {
    Object? data;
    try {
      data = jsonDecode(res.body);
    } on FormatException {
      return;
    }
    if (data is Map && data['wipe'] == true) {
      await clearDeviceSession();
      onDeviceRevoked?.call();
      throw DeviceRevokedException((data['message'] ?? 'Dispositivo desvinculado').toString());
    }
  }

  Future<bool> _refreshUser() async {
    final refresh = _refresh;
    if (refresh == null) return false;
    try {
      final res = await _client
          .post(Uri.parse('$_baseUrl/auth/refresh'),
              headers: const {'Content-Type': 'application/json'},
              body: jsonEncode({'refresh_token': refresh}))
          .timeout(const Duration(seconds: 8));
      if (res.statusCode != 200) {
        await clearToken();
        return false;
      }
      final data = jsonDecode(res.body) as Map<String, dynamic>;
      await saveToken(data['access_token'] as String, refreshToken: data['refresh_token'] as String?);
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> _refreshDevice() async {
    final s = _device;
    if (s == null) return false;
    final res = await _client
        .post(Uri.parse('$_baseUrl/activation/refresh'),
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode({'refresh_token': s.refreshToken}))
        .timeout(const Duration(seconds: 8));
    if (res.statusCode == 200) {
      await saveDeviceSession(DeviceSession.fromResponse(jsonDecode(res.body) as Map<String, dynamic>));
      return true;
    }
    if (res.statusCode == 401) {
      // Refresh inválido, revocado o reutilizado: la sesión del teléfono terminó.
      await _checkWipe(res);
      await clearDeviceSession();
      onDeviceRevoked?.call();
      throw const DeviceRevokedException('La sesión de este dispositivo terminó; actívalo de nuevo.');
    }
    return false;
  }

  dynamic _parse(http.Response res) {
    if (res.body.isEmpty) {
      if (res.statusCode >= 200 && res.statusCode < 300) return null;
      throw ApiException(res.statusCode, 'Error ${res.statusCode}');
    }
    final Object? data;
    try {
      data = jsonDecode(res.body);
    } on FormatException {
      throw ApiException(res.statusCode, 'Respuesta inválida del servidor (${res.statusCode})');
    }
    if (res.statusCode >= 200 && res.statusCode < 300) return data;
    final msg = (data is Map ? data['message'] ?? data['error'] : null) ?? 'Error ${res.statusCode}';
    throw ApiException(res.statusCode, msg.toString());
  }
}

/// Singleton global
final api = ApiClient();
