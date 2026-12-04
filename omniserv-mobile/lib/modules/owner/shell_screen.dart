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

class _ShellScreenState extends State<ShellScreen> {
  // Orden de izquierda a derecha según el uso: Inicio es la pantalla principal.
  int _index = 0;
  static const _cobrar = 1, _agenda = 2;

  static const _titles = ['Tu negocio hoy', 'Cobrar', 'Agenda', 'Más opciones'];

  @override
  void initState() {
    super.initState();
    // Cargar datos al entrar al shell
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AppState>().loadAll();
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();

    final pages = [
      HoyScreen(
        onCobrar: () => setState(() => _index = _cobrar),
        onAgenda: () => setState(() => _index = _agenda),
      ),
      const CobrarScreen(),
      const AgendaScreen(),
      MasScreen(
        onLogout: () {
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(builder: (_) => const ActivationScreen()),
          );
        },
      ),
    ];

    return Scaffold(
      backgroundColor: _index == _cobrar ? OmniColors.paper : OmniColors.canvas,
      appBar: _index == _cobrar
          ? null
          : AppBar(
              title: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(_titles[_index]),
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
                child: Divider(height: 1, thickness: 1, color: OmniColors.dividerStrong),
              ),
              actions: [
                // Indicador de carga
                if (state.loadState == LoadState.loading)
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16),
                    child: Center(child: SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: OmniColors.secondary))),
                  ),
              ],
            ),
      body: IndexedStack(
        index: _index,
        children: pages,
      ),
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Divider(height: 1, thickness: 1, color: OmniColors.dividerStrong),
          NavigationBar(
            selectedIndex: _index,
            onDestinationSelected: (i) => setState(() => _index = i),
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.home_outlined),
                selectedIcon: Icon(Icons.home),
                label: 'Inicio',
                tooltip: 'Resumen del día',
              ),
              NavigationDestination(
                icon: Icon(Icons.point_of_sale_outlined),
                selectedIcon: Icon(Icons.point_of_sale),
                label: 'Cobrar',
                tooltip: 'Registrar una venta',
              ),
              NavigationDestination(
                icon: Icon(Icons.calendar_today_outlined),
                selectedIcon: Icon(Icons.calendar_today),
                label: 'Agenda',
                tooltip: 'Citas y reservas',
              ),
              NavigationDestination(
                icon: Icon(Icons.apps),
                selectedIcon: Icon(Icons.apps),
                label: 'Más',
                tooltip: 'Clientes, inventario, reportes, QR y ajustes',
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
    final shiftStr = shift != null ? 'turno abierto' : 'sin turno';
    return '$name · $shiftStr';
  }
}
