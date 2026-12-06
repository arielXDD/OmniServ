/// Servidor local de la web empaquetada en la app (D.16).
///
/// `scripts/build-plantillas.sh` compila omniserv-web y copia `dist/` a `assets/web/`.
/// Este servidor la sirve en `http://127.0.0.1:PUERTO` (solo dentro del teléfono) para que
/// el WebView muestre las plantillas tal cual la web, sin internet. Lo que pida `/api/`
/// (por ejemplo, el pago simulado de "Arma tu plan") se reenvía a la API configurada.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';

import 'package:omniserv_mobile/core/net/api_client.dart';

class WebBundleServer {
  WebBundleServer._();
  static final instance = WebBundleServer._();

  HttpServer? _server;
  final _client = HttpClient()..connectionTimeout = const Duration(seconds: 8);

  /// Origen local, p. ej. http://127.0.0.1:41234. Arranca el servidor la primera vez.
  Future<String> origin() async {
    final s = _server ??= await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    if (!_listening) {
      _listening = true;
      s.listen(_handle);
    }
    return 'http://127.0.0.1:${s.port}';
  }

  bool _listening = false;

  static const _mime = {
    'html': 'text/html; charset=utf-8',
    'js': 'text/javascript; charset=utf-8',
    'css': 'text/css; charset=utf-8',
    'json': 'application/json',
    'svg': 'image/svg+xml',
    'png': 'image/png',
    'jpg': 'image/jpeg',
    'jpeg': 'image/jpeg',
    'webp': 'image/webp',
    'ico': 'image/x-icon',
    'woff2': 'font/woff2',
    'webmanifest': 'application/manifest+json',
    'txt': 'text/plain; charset=utf-8',
  };

  Future<void> _handle(HttpRequest req) async {
    final res = req.response;
    try {
      final path = req.uri.path;
      if (path.startsWith('/api/')) {
        await _proxy(req);
        return;
      }
      // Sin "..": nunca se sale de assets/web.
      if (path.contains('..')) {
        res.statusCode = HttpStatus.badRequest;
        await res.close();
        return;
      }
      final rel = path == '/' ? 'index.html' : path.substring(1);
      ByteData data;
      var file = rel;
      try {
        data = await rootBundle.load('assets/web/$rel');
      } catch (_) {
        // Rutas de la SPA (p. ej. /terminos) sin archivo: index.html de esa carpeta o el raíz.
        try {
          file = '$rel/index.html';
          data = await rootBundle.load('assets/web/$file');
        } catch (_) {
          file = 'index.html';
          data = await rootBundle.load('assets/web/index.html');
        }
      }
      final ext = file.contains('.') ? file.split('.').last.toLowerCase() : 'html';
      res.headers.set(HttpHeaders.contentTypeHeader, _mime[ext] ?? 'application/octet-stream');
      res.headers.set(HttpHeaders.cacheControlHeader, 'no-cache');
      var bytes = data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
      if (ext == 'html') bytes = _ajustesApp(bytes);
      res.add(bytes);
      await res.close();
    } catch (_) {
      try {
        res.statusCode = HttpStatus.internalServerError;
        await res.close();
      } catch (_) {}
    }
  }

  /// Dentro de la app no se muestra el aviso de cookies de la web (es una app, no un sitio)
  /// el tema empieza claro (igual que en los videos y el manual) y se ocultan los botones del editor.
  static const _script = '<script>try{localStorage.setItem("omniserv-aviso-cookies","1");'
      'if(!localStorage.getItem("omniserv-galeria-tema"))localStorage.setItem("omniserv-galeria-tema","light")}catch(e){}</script>'
      // Los botones flotantes "Personalizar" y "App" son del editor de la web: en la app tapan la barra de abajo.
      '<style>[data-studio-launcher]{display:none!important}</style>';

  static Uint8List _ajustesApp(Uint8List html) {
    final s = utf8.decode(html, allowMalformed: true);
    // Sin zoom de pellizco: la app se ajusta sola al ancho del teléfono y no se "encoge".
    var t = s.replaceFirst(RegExp(r'<meta name="viewport"[^>]*>'),
        '<meta name="viewport" content="width=device-width, initial-scale=1, maximum-scale=1, user-scalable=no, viewport-fit=cover" />');
    final i = t.indexOf('<head>');
    if (i < 0) return Uint8List.fromList(utf8.encode(t));
    t = t.replaceRange(i + 6, i + 6, _script);
    return Uint8List.fromList(utf8.encode(t));
  }

  /// Reenvía /api/* a la API configurada en la app (la misma de "Mi negocio").
  Future<void> _proxy(HttpRequest req) async {
    final base = Uri.parse(api.baseUrl);
    final target = base.replace(path: req.uri.path, query: req.uri.hasQuery ? req.uri.query : null);
    final res = req.response;
    try {
      final out = await _client.openUrl(req.method, target);
      for (final h in ['content-type', 'accept', 'authorization']) {
        final v = req.headers.value(h);
        if (v != null) out.headers.set(h, v);
      }
      // La API valida el Origin en algunas rutas; se manda el de la web pública de desarrollo.
      out.headers.set('origin', 'http://localhost:5173');
      await out.addStream(req);
      final upstream = await out.close();
      res.statusCode = upstream.statusCode;
      final ct = upstream.headers.contentType;
      if (ct != null) res.headers.contentType = ct;
      await res.addStream(upstream);
      await res.close();
    } catch (_) {
      res.statusCode = HttpStatus.badGateway;
      res.headers.contentType = ContentType.json;
      res.write('{"message":"No hay conexión con el servidor de OmniServ."}');
      await res.close();
    }
  }
}
