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
  final _email = TextEditingController(text: 'admin@demo.com');
  final _password = TextEditingController(text: 'OmniServ2026!');
  bool _loading = false;
  String? _error;
  bool _showPass = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (_loading) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    final state = context.read<AppState>();
    final err = await state.login(_email.text.trim(), _password.text);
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
                  child: Column(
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
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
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
