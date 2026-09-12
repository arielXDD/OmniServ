import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'screens/login_screen.dart';
import 'screens/shell_screen.dart';
import 'state/app_state.dart';
import 'services/api_client.dart';
import 'theme/omni_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('es_MX', null);
  await api.loadToken();
  runApp(
    ChangeNotifierProvider(
      create: (_) => AppState(),
      child: const OmniServApp(),
    ),
  );
}

class OmniServApp extends StatelessWidget {
  const OmniServApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'OmniServ',
      debugShowCheckedModeBanner: false,
      theme: OmniTheme.light(),
      home: const _Splash(),
    );
  }
}

/// Pantalla de carga inicial. Verifica token guardado y redirige.
class _Splash extends StatefulWidget {
  const _Splash();
  @override
  State<_Splash> createState() => _SplashState();
}

class _SplashState extends State<_Splash> {
  @override
  void initState() {
    super.initState();
    _check();
  }

  Future<void> _check() async {
    // Esperar un frame para que el árbol esté construido
    await Future.delayed(Duration.zero);
    if (!mounted) return;

    if (!api.hasToken) {
      _goLogin();
      return;
    }

    // Intentar cargar datos con el token guardado
    try {
      final state = context.read<AppState>();
      final meData = await api.get('/auth/me');
      if (!mounted) return;
      // Parsear usuario manualmente
      state.user = meData != null
          ? null // Se establece en loadAll via login guard
          : null;
      // Forzar usuario desde meData
      state.setUserFromJson(meData);
      await state.loadAll();
      if (!mounted) return;
      _goShell();
    } catch (_) {
      await api.clearToken();
      if (mounted) _goLogin();
    }
  }

  void _goLogin() => Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
      );

  void _goShell() => Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const ShellScreen()),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: OmniColors.canvas,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: OmniColors.ink,
                borderRadius: BorderRadius.circular(2),
              ),
              child: const Icon(Icons.auto_awesome, color: Colors.white, size: 20),
            ),
            const SizedBox(height: 16),
            const CircularProgressIndicator(color: OmniColors.ink, strokeWidth: 2),
          ],
        ),
      ),
    );
  }
}
