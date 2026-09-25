import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../services/api_client.dart';
import '../state/app_state.dart';
import '../theme/omni_theme.dart';
import 'shell_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  // Credenciales demo precargadas solo en builds de depuración (hallazgo H6).
  final _email = TextEditingController(text: kDebugMode ? 'admin@demo.com' : '');
  final _password = TextEditingController(text: kDebugMode ? 'OmniServ2026!' : '');
  final _mfaCode = TextEditingController();
  final _pairingCode = TextEditingController();
  final _deviceName = TextEditingController(text: 'Terminal Móvil');

  bool _loading = false;
  String? _error;
  bool _showPass = false;

  bool _mfaRequired = false;
  String? _mfaToken;
  bool _isPairingMode = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _mfaCode.dispose();
    _pairingCode.dispose();
    _deviceName.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (_loading) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    final state = context.read<AppState>();
    final res = await state.login(_email.text.trim(), _password.text);
    if (!mounted) return;

    if (res.mfaRequired) {
      setState(() {
        _loading = false;
        _mfaRequired = true;
        _mfaToken = res.mfaToken;
        _error = null;
      });
      return;
    }

    if (res.error != null) {
      setState(() {
        _loading = false;
        _error = res.error;
      });
    } else {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const ShellScreen()),
      );
    }
  }

  Future<void> _verifyMFA() async {
    if (_loading || _mfaToken == null) return;
    if (_mfaCode.text.trim().isEmpty) {
      setState(() => _error = 'Ingresa el código de 6 dígitos');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });

    final state = context.read<AppState>();
    final err = await state.loginMFA(_mfaToken!, _mfaCode.text.trim());
    if (!mounted) return;

    if (err != null) {
      setState(() {
        _loading = false;
        _error = err;
      });
    } else {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const ShellScreen()),
      );
    }
  }

  Future<void> _enroll() async {
    if (_loading) return;
    if (_pairingCode.text.trim().isEmpty) {
      setState(() => _error = 'Ingresa el código de vinculación');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    final state = context.read<AppState>();
    final err = await state.enrollDevice(
      pairingCode: _pairingCode.text.trim(),
      deviceName: _deviceName.text.trim().isNotEmpty ? _deviceName.text.trim() : 'Terminal Móvil',
    );
    if (!mounted) return;
    if (err != null) {
      setState(() {
        _loading = false;
        _error = err;
      });
    } else {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const ShellScreen()),
      );
    }
  }

  void _resetMfa() {
    setState(() {
      _mfaRequired = false;
      _mfaToken = null;
      _mfaCode.clear();
      _error = null;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: OmniColors.canvas,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(28),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: Colors.white,
                  border: Border.all(color: OmniColors.dividerStrong),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(28),
                  child: _mfaRequired
                      ? _buildMfaForm()
                      : _isPairingMode
                          ? _buildPairingForm()
                          : _buildLoginForm(),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLoginForm() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Logo
        Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: OmniColors.ink,
                borderRadius: BorderRadius.circular(2),
              ),
              child: const Icon(Icons.auto_awesome, color: Colors.white, size: 18),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'OmniServ',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  'Tu negocio, en todas partes',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 11,
                    color: OmniColors.muted,
                  ),
                ),
              ],
            ),
          ],
        ),

        const SizedBox(height: 28),
        const _Label('Correo electrónico'),
        const SizedBox(height: 6),
        TextField(
          controller: _email,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.next,
          autocorrect: false,
          enabled: !_loading,
        ),
        const SizedBox(height: 14),
        const _Label('Contraseña'),
        const SizedBox(height: 6),
        TextField(
          controller: _password,
          obscureText: !_showPass,
          textInputAction: TextInputAction.done,
          enabled: !_loading,
          onSubmitted: (_) => _login(),
          decoration: InputDecoration(
            suffixIcon: IconButton(
              icon: Icon(
                _showPass ? Icons.visibility_off : Icons.visibility,
                size: 18,
                color: OmniColors.secondary,
              ),
              onPressed: () => setState(() => _showPass = !_showPass),
            ),
          ),
        ),

        if (_error != null) ...[
          const SizedBox(height: 12),
          _ErrorBanner(_error!),
        ],

        const SizedBox(height: 18),
        FilledButton(
          onPressed: _loading ? null : _login,
          child: _loading
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                )
              : const Text('Iniciar sesión'),
        ),

        const SizedBox(height: 12),
        OutlinedButton.icon(
          icon: const Icon(Icons.devices_other, size: 16),
          label: const Text('Vincular terminal (Código PIN)'),
          onPressed: () => setState(() {
            _isPairingMode = true;
            _error = null;
          }),
        ),

        const SizedBox(height: 10),
        InkWell(
          onTap: () => _showServerConfigDialog(context),
          borderRadius: BorderRadius.circular(2),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.dns_outlined, size: 14, color: OmniColors.muted),
                const SizedBox(width: 6),
                Text(
                  api.baseUrl.replaceAll('/api/v1', ''),
                  style: GoogleFonts.jetBrainsMono(
                    fontSize: 11,
                    color: OmniColors.muted,
                    decoration: TextDecoration.underline,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPairingForm() {
    return Column(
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
              child: const Icon(Icons.qr_code, color: Colors.white, size: 18),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Vincular Terminal',
                  style: GoogleFonts.plusJakartaSans(fontSize: 18, fontWeight: FontWeight.w800),
                ),
                Text(
                  'Enrolamiento rápido',
                  style: GoogleFonts.plusJakartaSans(fontSize: 11, color: OmniColors.muted),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 16),
        Text(
          'Ingresa la Clave de Plantilla contratada (ej. OMNI-INV-2026) o el PIN de vinculación de 8 caracteres del panel Web para descargar tus módulos:',
          style: GoogleFonts.plusJakartaSans(fontSize: 13, color: OmniColors.muted, height: 1.4),
        ),
        const SizedBox(height: 16),
        const _Label('Clave de Plantilla o Código PIN'),
        const SizedBox(height: 6),
        TextField(
          controller: _pairingCode,
          textCapitalization: TextCapitalization.characters,
          maxLength: 16,
          style: GoogleFonts.jetBrainsMono(fontSize: 16, fontWeight: FontWeight.w800, letterSpacing: 2),
          textAlign: TextAlign.center,
          decoration: const InputDecoration(counterText: '', hintText: 'OMNI-INV-2026 / ABCD1234'),
        ),
        const SizedBox(height: 12),
        const _Label('Nombre del dispositivo'),
        const SizedBox(height: 6),
        TextField(
          controller: _deviceName,
          decoration: const InputDecoration(hintText: 'Ej. Tablet Salón 1'),
        ),
        if (_error != null) ...[
          const SizedBox(height: 12),
          _ErrorBanner(_error!),
        ],
        const SizedBox(height: 18),
        FilledButton(
          onPressed: _loading ? null : _enroll,
          child: _loading
              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
              : const Text('Vincular y Entrar'),
        ),
        const SizedBox(height: 8),
        TextButton(
          onPressed: () => setState(() {
            _isPairingMode = false;
            _error = null;
          }),
          child: const Text('Volver a inicio de sesión normal'),
        ),
      ],
    );
  }

  Widget _buildMfaForm() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: OmniColors.cash,
                borderRadius: BorderRadius.circular(2),
              ),
              child: const Icon(Icons.security, color: Colors.white, size: 18),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Doble Factor (MFA)',
                  style: GoogleFonts.plusJakartaSans(fontSize: 18, fontWeight: FontWeight.w800),
                ),
                Text(
                  'Seguridad requerida',
                  style: GoogleFonts.plusJakartaSans(fontSize: 11, color: OmniColors.muted),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 16),
        Text(
          'Ingresa el código de 6 dígitos generado por tu app de autenticación (Google Authenticator, Microsoft Auth, etc.):',
          style: GoogleFonts.plusJakartaSans(fontSize: 13, color: OmniColors.muted, height: 1.4),
        ),
        const SizedBox(height: 20),
        const _Label('Código de 6 dígitos'),
        const SizedBox(height: 6),
        TextField(
          controller: _mfaCode,
          keyboardType: TextInputType.number,
          textInputAction: TextInputAction.done,
          autofocus: true,
          maxLength: 6,
          style: GoogleFonts.jetBrainsMono(fontSize: 20, fontWeight: FontWeight.w800, letterSpacing: 4),
          textAlign: TextAlign.center,
          enabled: !_loading,
          onSubmitted: (_) => _verifyMFA(),
          decoration: const InputDecoration(
            counterText: '',
            hintText: '000000',
          ),
        ),
        if (_error != null) ...[
          const SizedBox(height: 12),
          _ErrorBanner(_error!),
        ],
        const SizedBox(height: 18),
        FilledButton(
          onPressed: _loading ? null : _verifyMFA,
          child: _loading
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                )
              : const Text('Verificar y entrar'),
        ),
        const SizedBox(height: 8),
        TextButton(
          onPressed: _loading ? null : _resetMfa,
          child: const Text('Volver al inicio de sesión'),
        ),
      ],
    );
  }

  void _showServerConfigDialog(BuildContext context) {
    final ctrl = TextEditingController(text: api.baseUrl.replaceAll('/api/v1', ''));
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Configurar Servidor API'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Ingresa la dirección IP o dominio del servidor de OmniServ donde corre el API (puerto 8080):',
              style: TextStyle(fontSize: 13, color: OmniColors.muted),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: ctrl,
              decoration: const InputDecoration(
                labelText: 'URL del servidor',
                hintText: 'http://192.168.100.15:8080',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
          FilledButton(
            onPressed: () async {
              await api.setBaseUrl(ctrl.text.trim());
              if (mounted) setState(() {});
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Text(
        text,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: OmniColors.secondary,
        ),
      );
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner(this.msg);
  final String msg;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: OmniColors.roseBg,
          border: Border.all(color: OmniColors.roseBorder),
          borderRadius: BorderRadius.circular(2),
        ),
        child: Text(
          msg,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: OmniColors.rose,
          ),
        ),
      );
}
