/// Códigos de activación `OMNI-XXXX-XXXX-XXXX` (M1.5).
///
/// Mismas reglas que el servidor (`internal/modules/activation/code.go`): 12 símbolos
/// del alfabeto sin caracteres ambiguos (sin I, L, O, 0, 1).
library;

const activationAlphabet = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';
const _codeLen = 12;
const _prefix = 'OMNI';

/// Devuelve los 12 símbolos canónicos o `null` si el texto no puede ser un código.
/// Acepta minúsculas, espacios, guiones y guiones bajos.
String? normalizeActivationCode(String input) {
  var s = input.toUpperCase().replaceAll(RegExp(r'[\s\-_]'), '');
  if (s.startsWith(_prefix)) s = s.substring(_prefix.length);
  if (s.length != _codeLen) return null;
  for (final ch in s.split('')) {
    if (!activationAlphabet.contains(ch)) return null;
  }
  return s;
}

/// `7KQ4XM2P9RTA` → `OMNI-7KQ4-XM2P-9RTA`.
String formatActivationCode(String body) =>
    '$_prefix-${body.substring(0, 4)}-${body.substring(4, 8)}-${body.substring(8, 12)}';

/// Extrae un código de lo que lea el escáner: el código solo, o un enlace como
/// `omniserv://activar?code=OMNI-...` o `https://.../activar?code=...`.
String? codeFromScan(String raw) {
  final uri = Uri.tryParse(raw.trim());
  final fromQuery = uri?.queryParameters['code'];
  if (fromQuery != null) {
    final n = normalizeActivationCode(fromQuery);
    if (n != null) return formatActivationCode(n);
  }
  final match = RegExp(r'OMNI[\s\-_]?[A-Z0-9]{4}[\s\-_]?[A-Z0-9]{4}[\s\-_]?[A-Z0-9]{4}', caseSensitive: false)
      .firstMatch(raw);
  final n = normalizeActivationCode(match?.group(0) ?? raw);
  return n == null ? null : formatActivationCode(n);
}

/// Mientras la persona escribe: mayúsculas, solo símbolos válidos y guiones
/// automáticos (`omni7kq4` → `OMNI-7KQ4`).
///
/// Si la persona escribe el código completo con "OMNI-", el prefijo no se duplica:
/// mientras va en "O", "OM", "OMN" se deja tal cual (la O y la I nunca son parte del
/// código) y al completar "OMNI" queda `OMNI-`.
String formatWhileTyping(String input) {
  var s = input.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');
  var conPrefijo = false;
  while (s.startsWith(_prefix)) {
    s = s.substring(_prefix.length);
    conPrefijo = true;
  }
  if (s.isNotEmpty && s.length < _prefix.length && _prefix.startsWith(s)) return s;
  if (s.isEmpty) return conPrefijo ? '$_prefix-' : '';
  s = s.split('').where(activationAlphabet.contains).take(_codeLen).join();
  final groups = <String>[];
  for (var i = 0; i < s.length; i += 4) {
    groups.add(s.substring(i, i + 4 > s.length ? s.length : i + 4));
  }
  return groups.isEmpty ? '' : '$_prefix-${groups.join('-')}';
}
