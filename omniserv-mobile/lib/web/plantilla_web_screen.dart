import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';

import 'package:omniserv_mobile/core/plantilla.dart';
import 'package:omniserv_mobile/shared/theme/omni_theme.dart';
import 'package:omniserv_mobile/web/web_bundle_server.dart';

/// Inicio de la app por plantilla (D.16): la app de la plantilla a pantalla completa, como el
/// producto terminado que eligió el dueño (empaquetada en la app, sin internet). No hay barra
/// inferior: la bolsa "Mi plan" (arriba, dentro de la app) abre [PlanScreen] para ver y
/// actualizar el plan, y desde ahí "Mi negocio" con las funciones reales contra la API.
class PlantillaWebScreen extends StatefulWidget {
  const PlantillaWebScreen({super.key, required this.miNegocio});

  /// Pantalla nativa de "Mi negocio" (activación / login y la app de siempre).
  final Widget miNegocio;

  @override
  State<PlantillaWebScreen> createState() => _PlantillaWebScreenState();
}

/// WebView de la web local: sin zoom de pellizco, con la letra del teléfono y solo la web local.
/// [onMensaje] recibe lo que la web manda por `window.OmniApp.postMessage(...)`.
WebViewController crearWebView(String origin, String path, {void Function(String)? onMensaje}) {
  final c = WebViewController()
    ..setJavaScriptMode(JavaScriptMode.unrestricted)
    ..setBackgroundColor(OmniColors.canvas)
    ..enableZoom(false)
    ..setNavigationDelegate(NavigationDelegate(
      // Solo la web local; los enlaces externos (YouTube, mapas…) no salen de la app.
      onNavigationRequest: (r) => r.url.startsWith(origin) || r.url.startsWith('about:')
          ? NavigationDecision.navigate
          : NavigationDecision.prevent,
    ));
  if (onMensaje != null) {
    c.addJavaScriptChannel('OmniApp', onMessageReceived: (m) => onMensaje(m.message));
  }
  c.loadRequest(Uri.parse('$origin$path'));
  return c;
}

/// La letra de la web sigue el tamaño de letra elegido en el teléfono (dentro de un rango
/// en el que el diseño no se rompe).
void ajustarLetra(BuildContext context, WebViewController c) {
  final p = c.platform;
  if (p is AndroidWebViewController) {
    final zoom = (MediaQuery.textScalerOf(context).scale(100)).round().clamp(85, 135);
    p.setTextZoom(zoom);
  }
}

class _PlantillaWebScreenState extends State<PlantillaWebScreen> {
  WebViewController? _c;
  String? _origin;
  String? _error;

  @override
  void initState() {
    super.initState();
    WebBundleServer.instance.origin().then((o) {
      if (!mounted) return;
      setState(() {
        _origin = o;
        _c = crearWebView(o, plantillaActual.webPath, onMensaje: _mensaje);
      });
    }).catchError((Object e) {
      if (mounted) setState(() => _error = 'No se pudo abrir la app: $e');
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_c != null) ajustarLetra(context, _c!);
  }

  void _mensaje(String m) {
    if (m == 'plan' && _origin != null) {
      Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => PlanScreen(origin: _origin!, miNegocio: widget.miNegocio),
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = _c;
    if (c != null) ajustarLetra(context, c);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        if (c != null && await c.canGoBack()) {
          await c.goBack();
        } else if (context.mounted) {
          // En el inicio de la app, Atrás sale de la app (como cualquier app terminada).
          await SystemNavigator.pop();
        }
      },
      child: Scaffold(
        backgroundColor: Colors.white,
        body: SafeArea(
          child: _error != null
              ? Center(child: Padding(padding: const EdgeInsets.all(24), child: Text(_error!)))
              : c == null
                  ? const Center(child: CircularProgressIndicator())
                  : WebViewWidget(key: const Key('web_plantilla'), controller: c),
        ),
      ),
    );
  }
}

/// "Mi plan": la página "Arma tu plan" para ver los paquetes y actualizarlos, con la entrada a
/// "Mi negocio" (activar con el código o entrar con la cuenta).
class PlanScreen extends StatefulWidget {
  const PlanScreen({super.key, required this.origin, required this.miNegocio});
  final String origin;
  final Widget miNegocio;

  @override
  State<PlanScreen> createState() => _PlanScreenState();
}

class _PlanScreenState extends State<PlanScreen> {
  late final WebViewController _c = crearWebView(widget.origin, '/?plan&embed');

  @override
  Widget build(BuildContext context) {
    ajustarLetra(context, _c);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        if (await _c.canGoBack()) {
          await _c.goBack();
        } else if (context.mounted) {
          Navigator.of(context).pop();
        }
      },
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          leading: IconButton(
            key: const Key('plan_cerrar'),
            icon: const Icon(Icons.close),
            tooltip: 'Volver a la app',
            onPressed: () => Navigator.of(context).pop(),
          ),
          title: const Text('Mi plan'),
          actions: [
            TextButton.icon(
              key: const Key('plan_mi_negocio'),
              onPressed: () => Navigator.of(context)
                  .push(MaterialPageRoute(builder: (_) => widget.miNegocio)),
              icon: const Icon(Icons.storefront_outlined),
              label: const Text('Activar'),
            ),
            const SizedBox(width: 8),
          ],
        ),
        body: WebViewWidget(key: const Key('web_plan'), controller: _c),
      ),
    );
  }
}
