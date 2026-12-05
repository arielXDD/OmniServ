import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

import 'package:omniserv_mobile/core/plantilla.dart';
import 'package:omniserv_mobile/shared/theme/omni_theme.dart';
import 'package:omniserv_mobile/web/web_bundle_server.dart';

/// Inicio de la app por plantilla (D.16): muestra la plantilla de la web tal cual
/// (empaquetada en la app, sin internet), "Arma tu plan" con sus paquetes y precios, y
/// "Mi negocio" con las funciones reales (cobro, QR, membresía) contra la API.
class PlantillaWebScreen extends StatefulWidget {
  const PlantillaWebScreen({super.key, required this.miNegocio});

  /// Pantalla nativa de "Mi negocio" (activación / login y la app de siempre).
  final Widget miNegocio;

  @override
  State<PlantillaWebScreen> createState() => _PlantillaWebScreenState();
}

class _PlantillaWebScreenState extends State<PlantillaWebScreen> {
  int _tab = 0;
  final _controllers = <int, WebViewController>{};
  String? _origin;
  String? _error;

  static const _planPath = '/?plan';

  @override
  void initState() {
    super.initState();
    WebBundleServer.instance.origin().then((o) {
      if (mounted) setState(() => _origin = o);
    }).catchError((Object e) {
      if (mounted) setState(() => _error = 'No se pudo abrir la plantilla: $e');
    });
  }

  WebViewController _controller(int tab) => _controllers.putIfAbsent(tab, () {
        final path = tab == 0 ? plantillaActual.webPath : _planPath;
        return WebViewController()
          ..setJavaScriptMode(JavaScriptMode.unrestricted)
          ..setBackgroundColor(OmniColors.canvas)
          ..setNavigationDelegate(NavigationDelegate(
            // Solo la web local; los enlaces externos (YouTube, mapas…) no salen de la app.
            onNavigationRequest: (r) => r.url.startsWith(_origin!) || r.url.startsWith('about:')
                ? NavigationDecision.navigate
                : NavigationDecision.prevent,
          ))
          ..loadRequest(Uri.parse('$_origin$path'));
      });

  Future<void> _select(int i) async {
    if (i == 2) {
      await Navigator.of(context).push(MaterialPageRoute(builder: (_) => widget.miNegocio));
      return;
    }
    if (i == _tab) {
      // Tocar otra vez la pestaña vuelve al inicio de esa pantalla.
      final c = _controllers[i];
      if (c != null && _origin != null) {
        await c.loadRequest(Uri.parse('$_origin${i == 0 ? plantillaActual.webPath : _planPath}'));
      }
      return;
    }
    setState(() => _tab = i);
  }

  @override
  Widget build(BuildContext context) {
    final ready = _origin != null;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final c = _controllers[_tab];
        if (c != null && await c.canGoBack()) {
          await c.goBack();
        } else if (_tab != 0) {
          setState(() => _tab = 0);
        } else if (context.mounted) {
          Navigator.of(context).maybePop();
        }
      },
      child: Scaffold(
        backgroundColor: OmniColors.canvas,
        body: SafeArea(
          bottom: false,
          child: _error != null
              ? Center(child: Padding(padding: const EdgeInsets.all(24), child: Text(_error!)))
              : !ready
                  ? const Center(child: CircularProgressIndicator())
                  : IndexedStack(
                      index: _tab,
                      children: [
                        WebViewWidget(key: const Key('web_plantilla'), controller: _controller(0)),
                        _tab == 1 || _controllers.containsKey(1)
                            ? WebViewWidget(key: const Key('web_plan'), controller: _controller(1))
                            : const SizedBox.shrink(),
                      ],
                    ),
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _tab,
          onDestinationSelected: _select,
          destinations: [
            NavigationDestination(
              key: const Key('tab_plantilla'),
              icon: const Icon(Icons.dashboard_outlined),
              selectedIcon: const Icon(Icons.dashboard),
              label: plantillaActual.webLabel,
              tooltip: 'La plantilla ${plantillaActual.appName}',
            ),
            const NavigationDestination(
              key: Key('tab_plan'),
              icon: Icon(Icons.shopping_bag_outlined),
              selectedIcon: Icon(Icons.shopping_bag),
              label: 'Arma tu plan',
              tooltip: 'Elige tus paquetes y ve el precio',
            ),
            const NavigationDestination(
              key: Key('tab_negocio'),
              icon: Icon(Icons.storefront_outlined),
              selectedIcon: Icon(Icons.storefront),
              label: 'Mi negocio',
              tooltip: 'Cobrar, QR, agenda y más funciones con tu cuenta',
            ),
          ],
        ),
      ),
    );
  }
}
