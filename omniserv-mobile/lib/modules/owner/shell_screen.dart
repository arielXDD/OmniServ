import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:omniserv_mobile/modules/owner/app_state.dart';
import 'package:omniserv_mobile/shared/theme/omni_theme.dart';
import 'package:omniserv_mobile/modules/agenda/agenda_screen.dart';
import 'package:omniserv_mobile/modules/pos/cobrar_screen.dart';
import 'package:omniserv_mobile/modules/owner/hoy_screen.dart';
import 'package:omniserv_mobile/modules/activation/activation_screen.dart';
import 'package:omniserv_mobile/modules/owner/mas_screen.dart';

class ShellScreen extends StatefulWidget {
  const ShellScreen({super.key});

  @override
  State<ShellScreen> createState() => _ShellScreenState();
}

/// Una pestaña de la barra inferior. Las de un módulo solo aparecen si está activo (D.15).
class _Tab {
  const _Tab(this.id, this.title, this.label, this.icon, this.selectedIcon, this.tooltip);
  final String id;
  final String title;
  final String label;
  final IconData icon;
  final IconData selectedIcon;
  final String tooltip;
}

class _ShellScreenState extends State<ShellScreen> {
  String _current = 'hoy'; // Hoy es la pantalla principal

  // Orden de izquierda a derecha según el uso: Inicio es la pantalla principal.
  static const _all = [
    _Tab('hoy', 'Tu negocio hoy', 'Inicio', Icons.home_outlined, Icons.home, 'Resumen del día'),
    _Tab('pos', 'Cobrar', 'Cobrar', Icons.point_of_sale_outlined, Icons.point_of_sale, 'Registrar una venta'),
    _Tab('agenda', 'Agenda', 'Agenda', Icons.calendar_today_outlined, Icons.calendar_today, 'Citas y reservas'),
    _Tab('mas', 'Más opciones', 'Más', Icons.apps, Icons.apps, 'Clientes, inventario, reportes, QR y ajustes'),
  ];

  @override
  void initState() {
    super.initState();
    // Cargar datos al entrar al shell
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AppState>().loadAll();
    });
  }

  Widget _page(String id) => switch (id) {
    'pos' => const CobrarScreen(),
    'agenda' => const AgendaScreen(),
    'hoy' => HoyScreen(
      onCobrar: () => setState(() => _current = 'pos'),
      onAgenda: () => setState(() => _current = 'agenda'),
    ),
    _ => MasScreen(
      onLogout: () {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const ActivationScreen()),
        );
      },
    ),
  };

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final tabs = [
      for (final t in _all)
        if (t.id == 'hoy' || t.id == 'mas' || state.hasModule(t.id)) t,
    ];
    // Si se quitó la función de la pestaña abierta, vuelve a Hoy.
    var index = tabs.indexWhere((t) => t.id == _current);
    if (index < 0) index = tabs.indexWhere((t) => t.id == 'hoy');
    final tab = tabs[index];
    final isCobrar = tab.id == 'pos';

    return Scaffold(
      backgroundColor: isCobrar ? OmniColors.paper : OmniColors.canvas,
      appBar: isCobrar
          ? null
          : AppBar(
              title: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(tab.title),
                  Text(
                    _subtitle(state),
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 12,
                      color: OmniColors.secondary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
              bottom: const PreferredSize(
                preferredSize: Size.fromHeight(1),
                child: Divider(
                  height: 1,
                  thickness: 1,
                  color: OmniColors.dividerStrong,
                ),
              ),
              actions: [
                // Indicador de carga
                if (state.loadState == LoadState.loading)
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16),
                    child: Center(
                      child: SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: OmniColors.secondary,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
      body: IndexedStack(
        index: index,
        children: [
          for (final t in tabs)
            KeyedSubtree(key: ValueKey(t.id), child: _page(t.id)),
        ],
      ),
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Divider(
            height: 1,
            thickness: 1,
            color: OmniColors.dividerStrong,
          ),
          NavigationBar(
            selectedIndex: index,
            onDestinationSelected: (i) => setState(() => _current = tabs[i].id),
            destinations: [
              for (final t in tabs)
                NavigationDestination(
                  key: Key('tab_${t.id}'),
                  icon: Icon(t.icon),
                  selectedIcon: Icon(t.selectedIcon),
                  label: t.label,
                  tooltip: t.tooltip,
                ),
            ],
          ),
        ],
      ),
    );
  }

  String _subtitle(AppState state) {
    final user = state.user;
    final shift = state.shift;
    final name = user?.name ?? 'Usuario';
    if (!state.hasModule('pos')) return name;
    final shiftStr = shift != null ? 'turno abierto' : 'sin turno';
    return '$name · $shiftStr';
  }
}
