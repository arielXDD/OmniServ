import 'package:omniserv_mobile/web/plantilla_web_screen.dart';
import 'package:omniserv_mobile/core/plantilla.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:omniserv_mobile/modules/activation/activation_screen.dart';
import 'package:omniserv_mobile/core/device_runtime.dart';
import 'package:omniserv_mobile/core/sync/background_sync.dart';
import 'package:omniserv_mobile/modules/device/device_shell.dart';
import 'package:omniserv_mobile/modules/activation/download_screen.dart';
import 'package:omniserv_mobile/modules/owner/shell_screen.dart';
import 'package:omniserv_mobile/modules/owner/app_state.dart';
import 'package:omniserv_mobile/core/config/env.dart';
import 'package:omniserv_mobile/core/net/api_client.dart';
import 'package:omniserv_mobile/shared/theme/omni_theme.dart';
import 'package:omniserv_mobile/shared/appearance.dart';
import 'package:omniserv_mobile/modules/help/manual_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('es_MX', null);
  // Un release sin URL https ni clave de licencias no debe funcionar (F2.3).
  final problems = releaseConfigProblems();
  if (problems.isNotEmpty) {
    runApp(_MisconfiguredApp(problems));
    return;
  }
  await api.init();
  await appearance.load();
  await DeviceRuntime.cleanupLegacy();
  await BackgroundSync.init().catchError((_) {});
  // Si el servidor desvincula el teléfono, se borra su sesión y se vuelve a activar (M1.8).
  api.onDeviceRevoked = () {
    // Borrado remoto: base local cifrada y su clave, licencia y sync programada (M1.8).
    deviceRuntime.wipe();
    BackgroundSync.cancel().catchError((_) {});
    _navigatorKey.currentState?.pushAndRemoveUntil(
      MaterialPageRoute(
        builder: (_) => const ActivationScreen(
          initialError: 'Este teléfono fue desvinculado del negocio. Actívalo de nuevo con un código.',
        ),
      ),
      (_) => false,
    );
  };
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AppState()),
        ChangeNotifierProvider.value(value: appearance),
      ],
      child: const OmniServApp(),
    ),
  );
}

final _navigatorKey = GlobalKey<NavigatorState>();

/// `--dart-define=WEB_PLANTILLA=true` (scripts/build-plantillas.sh): la app abre en la plantilla
/// de la web empaquetada en assets/web. Sin ella (tests, release de siempre) abre como antes.
const _webPlantilla = bool.fromEnvironment('WEB_PLANTILLA');

/// Se muestra solo si el build de release se compiló sin la configuración obligatoria.
class _MisconfiguredApp extends StatelessWidget {
  const _MisconfiguredApp(this.problems);
  final List<String> problems;

  @override
  Widget build(BuildContext context) => MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Scaffold(
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                'Esta versión de OmniServ no está configurada correctamente y no puede usarse.\n\n'
                '${problems.join('\n')}\n\nDescarga la app desde la tienda oficial.',
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ),
      );
}

class OmniServApp extends StatelessWidget {
  const OmniServApp({super.key});

  @override
  Widget build(BuildContext context) {
    final look = context.watch<Appearance>();
    return MaterialApp(
      title: plantillaActual.appName,
      navigatorKey: _navigatorKey,
      debugShowCheckedModeBanner: false,
      theme: OmniTheme.light(haptics: look.haptics),
      // Letra más grande: se aplica sobre la escala que ya pida el sistema del teléfono.
      builder: (context, child) {
        final mq = MediaQuery.of(context);
        return MediaQuery(data: mq.copyWith(textScaler: look.scaler(mq.textScaler)), child: child!);
      },
      // APK de plantilla (D.16): abre en la plantilla de la web y "Mi negocio" lleva a la app de siempre.
      home: _webPlantilla ? const PlantillaWebScreen(miNegocio: _Splash()) : const _Splash(),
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
    // Primera vez: el manual de usuario antes de cualquier otra pantalla.
    if (!await ManualScreen.seen() && mounted) await ManualScreen.open(context);
    if (!mounted) return;

    // 1) Teléfono activado con código: su propia sesión (M1.5).
    final device = api.device;
    if (device != null) {
      // Si la descarga inicial no terminó (p. ej. se cortó la red), se retoma (M1.6).
      final done = await deviceRuntime.isDownloadDone(device.deviceId);
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => done ? const DeviceShell() : const DownloadScreen()),
      );
      return;
    }
    // 2) Sin sesión: la app vacía solo pide el código de activación.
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
        MaterialPageRoute(builder: (_) => const ActivationScreen()),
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
