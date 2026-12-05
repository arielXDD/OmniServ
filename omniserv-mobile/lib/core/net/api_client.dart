import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:omniserv_mobile/core/config/env.dart';
import 'package:omniserv_mobile/core/models/device_session.dart';
import 'package:omniserv_mobile/core/security/secure_store.dart';
import 'package:omniserv_mobile/core/net/tls_pinning.dart';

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

  /// Cliente HTTP: con pinning de anclas TLS en release (F2.4).
  late final http.Client _client = _clientOverride ?? createAppHttpClient();

  String get baseUrl => _baseUrl;

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_legacyTokenKey);
    // La URL del build manda; la guardada solo se usa en desarrollo.
    _baseUrl = configuredApiBaseUrl ?? _defaultBaseUrl;
    final savedUrl = prefs.getString(_urlKey);
    if (serverUrlEditable && savedUrl != null && savedUrl.isNotEmpty) {
      _baseUrl = savedUrl;
    } else if (!serverUrlEditable) {
      await prefs.remove(_urlKey);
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

  /// Cambia la dirección del servidor. Solo en desarrollo: en release la URL es la
  /// fijada en el build (API_BASE_URL) y no se puede cambiar desde la app (F2.3).
  Future<void> setBaseUrl(String url) async {
    if (!serverUrlEditable) return;
    _baseUrl = normalizeApiBaseUrl(url);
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

  /// POST con el cuerpo JSON ya serializado (el outbox necesita enviar los bytes
  /// exactos del payload que firmó con SHA-256).
  Future<dynamic> postEncoded(String path, String json, {Duration timeout = const Duration(seconds: 30)}) =>
      _send('POST', path, json, false, timeout);

  Future<dynamic> _send(String method, String path,
      [Object? body, bool retried = false, Duration timeout = const Duration(seconds: 8)]) async {
    final req = http.Request(method, Uri.parse('$_baseUrl$path'))..headers.addAll(_headersFor(path));
    if (body != null) req.body = body is String ? body : jsonEncode(body);
    final res = await http.Response.fromStream(
      await _client.send(req).timeout(timeout),
    );
    if (res.statusCode == 401) {
      if (_isDevicePath(path)) {
        await _checkWipe(res);
        if (!retried && await _refreshDevice()) return _send(method, path, body, true, timeout);
      } else if (!retried && !path.startsWith('/auth/login') && await _refreshUser()) {
        return _send(method, path, body, true, timeout);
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

  /// Renueva el token del usuario para que traiga los módulos actuales del negocio
  /// (después de agregar o quitar funciones de la membresía, D.15).
  Future<bool> refreshSession() => _refreshUser();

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
