import 'package:omniserv_mobile/core/plantilla.dart';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import 'package:omniserv_mobile/core/config/env.dart';
import 'package:omniserv_mobile/modules/activation/activation_code.dart';
import 'package:omniserv_mobile/core/net/api_client.dart';
import 'package:omniserv_mobile/modules/owner/app_state.dart';
import 'package:omniserv_mobile/shared/theme/omni_theme.dart';
import 'package:omniserv_mobile/modules/owner/server_config_dialog.dart';
import 'package:omniserv_mobile/modules/activation/download_screen.dart';
import 'package:omniserv_mobile/modules/owner/login_screen.dart';
import 'package:omniserv_mobile/modules/activation/qr_scan_screen.dart';

/// Pantalla única de la app vacía (M1.5): pide el código de activación que el dueño
/// generó en el panel (Configuración → Códigos de activación) o lo lee de un QR.
class ActivationScreen extends StatefulWidget {
  const ActivationScreen({super.key, this.initialError});

  /// Mensaje a mostrar al llegar (p. ej. "este dispositivo fue desvinculado").
  final String? initialError;

  @override
  State<ActivationScreen> createState() => _ActivationScreenState();
}

class _ActivationScreenState extends State<ActivationScreen> {
  final _code = TextEditingController();
  final _name = TextEditingController();
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _error = widget.initialError;
  }

  @override
  void dispose() {
    _code.dispose();
    _name.dispose();
    super.dispose();
  }

  bool get _canScan => !kIsWeb && (Platform.isAndroid || Platform.isIOS);

  String get _platformName {
    if (kIsWeb) return 'Web';
    if (Platform.isAndroid) return 'Android';
    if (Platform.isIOS) return 'iOS';
    return Platform.operatingSystem;
  }

  Future<void> _activate() async {
    if (_loading) return;
    final body = normalizeActivationCode(_code.text);
    if (body == null) {
      setState(
        () => _error = 'El código debe tener el formato OMNI-XXXX-XXXX-XXXX.',
      );
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    final err = await context
        .read<AppState>()
        .activateDevice(formatActivationCode(body), {
          'name': _name.text.trim(),
          'model': _platformName,
          'os': kIsWeb ? 'web' : Platform.operatingSystemVersion,
          'app_version': '1.0.0',
        });
    if (!mounted) return;
    if (err != null) {
      setState(() {
        _loading = false;
        _error = err;
      });
      return;
    }
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const DownloadScreen()),
    );
  }

  Future<void> _scan() async {
    final raw = await Navigator.of(
      context,
    ).push<String>(MaterialPageRoute(builder: (_) => const QrScanScreen()));
    if (raw == null || !mounted) return;
    final code = codeFromScan(raw);
    if (code == null) {
      setState(
        () => _error = 'El QR no contiene un código de activación de OmniServ.',
      );
      return;
    }
    _code.text = code;
    await _activate();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: OmniColors.canvas,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: Colors.white,
                  border: Border.all(color: OmniColors.dividerStrong),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: OmniColors.ink,
                              borderRadius: BorderRadius.circular(2),
                            ),
                            child: const Icon(
                              Icons.auto_awesome,
                              color: Colors.white,
                              size: 18,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Text(
                            plantillaActual.appName,
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 22),
                      Text(
                        'Activa este teléfono',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Escribe la clave de activación que recibiste al pagar tu plan (la ves en "Mi cuenta" del sitio) '
                        'o un código que generó el dueño en Ajustes. Se descargarán solo los módulos contratados.',
                        style: TextStyle(
                          fontSize: 13,
                          color: OmniColors.secondary,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 20),
                      if (_canScan) ...[
                        FilledButton.icon(
                          key: const Key('scan_button'),
                          icon: const Icon(Icons.qr_code_scanner, size: 18),
                          label: const Text('Escanear código QR'),
                          onPressed: _loading ? null : _scan,
                        ),
                        const SizedBox(height: 14),
                        const Row(
                          children: [
                            Expanded(child: Divider()),
                            Padding(
                              padding: EdgeInsets.symmetric(horizontal: 8),
                              child: Text(
                                'o escríbelo',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: OmniColors.muted,
                                ),
                              ),
                            ),
                            Expanded(child: Divider()),
                          ],
                        ),
                        const SizedBox(height: 14),
                      ],
                      TextField(
                        key: const Key('code_field'),
                        controller: _code,
                        enabled: !_loading,
                        autocorrect: false,
                        enableSuggestions: false,
                        textCapitalization: TextCapitalization.characters,
                        textInputAction: TextInputAction.next,
                        inputFormatters: [_ActivationCodeFormatter()],
                        style: GoogleFonts.jetBrainsMono(
                          fontSize: 17,
                          letterSpacing: 1.2,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Código de activación',
                          hintText: 'OMNI-XXXX-XXXX-XXXX',
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        key: const Key('name_field'),
                        controller: _name,
                        enabled: !_loading,
                        maxLength: 60,
                        textInputAction: TextInputAction.done,
                        onSubmitted: (_) => _activate(),
                        decoration: const InputDecoration(
                          labelText: 'Nombre de este teléfono (opcional)',
                          hintText: 'Ej. Caja 2, Bodega',
                          counterText: '',
                        ),
                      ),
                      if (_error != null) ...[
                        const SizedBox(height: 12),
                        Container(
                          key: const Key('activation_error'),
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: OmniColors.roseBg,
                            border: Border.all(color: OmniColors.roseBorder),
                            borderRadius: BorderRadius.circular(2),
                          ),
                          child: Text(
                            _error!,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: OmniColors.rose,
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 16),
                      FilledButton(
                        key: const Key('activate_button'),
                        onPressed: _loading ? null : _activate,
                        child: _loading
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2,
                                ),
                              )
                            : const Text('Activar'),
                      ),
                      const SizedBox(height: 18),
                      TextButton(
                        onPressed: _loading
                            ? null
                            : () => Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => const LoginScreen(),
                                ),
                              ),
                        child: const Text('Soy dueño: entrar con correo'),
                      ),
                      if (serverUrlEditable)
                        TextButton.icon(
                          icon: const Icon(Icons.dns_outlined, size: 14),
                          label: Text(
                            api.baseUrl.replaceAll('/api/v1', ''),
                            style: GoogleFonts.jetBrainsMono(fontSize: 11),
                          ),
                          onPressed: _loading
                              ? null
                              : () async {
                                  if (await showServerConfigDialog(context) &&
                                      mounted) {
                                    setState(() {});
                                  }
                                },
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Da formato al código mientras se escribe: mayúsculas, solo símbolos válidos y
/// guiones automáticos.
class _ActivationCodeFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    var formatted = formatWhileTyping(newValue.text);
    // Al borrar desde "OMNI-" el formato lo volvería a poner: se vacía el campo.
    if (newValue.text.length < oldValue.text.length && formatted == oldValue.text) formatted = '';
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}
