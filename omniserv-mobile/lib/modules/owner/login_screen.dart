import 'package:omniserv_mobile/core/plantilla.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:omniserv_mobile/core/config/env.dart';
import 'package:omniserv_mobile/core/net/api_client.dart';
import 'package:omniserv_mobile/modules/owner/app_state.dart';
import 'package:omniserv_mobile/shared/theme/omni_theme.dart';
import 'package:omniserv_mobile/modules/owner/server_config_dialog.dart';
import 'package:omniserv_mobile/modules/owner/shell_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  // Credenciales demo precargadas solo en builds de depuración (hallazgo H6). En las APK de
  // prueba por plantilla (profile, D.16) solo se precarga el correo del negocio de prueba.
  final _email = TextEditingController(
    text: kDebugMode
        ? 'admin@demo.com'
        : !kReleaseMode
            ? (plantillaActual.id == 'general' ? 'admin@demo.com' : '${plantillaActual.id}@demo.com')
            : '',
  );
  final _password = TextEditingController(
    text: kDebugMode ? 'OmniServ2026!' : '',
  );
  final _mfaCode = TextEditingController();

  bool _loading = false;
  String? _error;
  bool _showPass = false;

  bool _mfaRequired = false;
  String? _mfaToken;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _mfaCode.dispose();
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
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const ShellScreen()),
        (_) => false,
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
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const ShellScreen()),
        (_) => false,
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
                  child: _mfaRequired ? _buildMfaForm() : _buildLoginForm(),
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
              child: const Icon(
                Icons.auto_awesome,
                color: Colors.white,
                size: 18,
              ),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  plantillaActual.appName,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  plantillaActual.id == 'general' ? 'Tu negocio, en todas partes' : plantillaActual.giro,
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
                  child: CircularProgressIndicator(
                    color: Colors.white,
                    strokeWidth: 2,
                  ),
                )
              : const Text('Iniciar sesión'),
        ),

        const SizedBox(height: 12),
        // Los teléfonos de empleados se activan con código (M1.5), no con este login.
        if (Navigator.of(context).canPop())
          OutlinedButton.icon(
            icon: const Icon(Icons.qr_code_2, size: 16),
            label: const Text('Activar con código'),
            onPressed: _loading ? null : () => Navigator.of(context).pop(),
          ),

        const SizedBox(height: 10),
        if (serverUrlEditable)
          InkWell(
            onTap: () async {
              if (await showServerConfigDialog(context) && mounted) {
                setState(() {});
              }
            },
            borderRadius: BorderRadius.circular(2),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.dns_outlined,
                    size: 14,
                    color: OmniColors.muted,
                  ),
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
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  'Seguridad requerida',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 11,
                    color: OmniColors.muted,
                  ),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 16),
        Text(
          'Ingresa el código de 6 dígitos generado por tu app de autenticación (Google Authenticator, Microsoft Auth, etc.):',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 13,
            color: OmniColors.muted,
            height: 1.4,
          ),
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
          style: GoogleFonts.jetBrainsMono(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            letterSpacing: 4,
          ),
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
                  child: CircularProgressIndicator(
                    color: Colors.white,
                    strokeWidth: 2,
                  ),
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
