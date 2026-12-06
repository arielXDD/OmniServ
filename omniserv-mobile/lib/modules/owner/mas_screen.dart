import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:omniserv_mobile/core/plantilla.dart';
import 'package:omniserv_mobile/modules/owner/app_state.dart';
import 'package:omniserv_mobile/shared/theme/omni_theme.dart';
import 'package:omniserv_mobile/shared/utils/format.dart';
import 'package:omniserv_mobile/shared/widgets/widgets.dart';
import 'package:omniserv_mobile/modules/activation/activation_screen.dart';
import 'package:omniserv_mobile/modules/crm/clientes_screen.dart';
import 'package:omniserv_mobile/modules/inventory/inventario_screen.dart';
import 'package:omniserv_mobile/modules/inventory/proveedores_screen.dart';
import 'package:omniserv_mobile/modules/owner/reportes_screen.dart';
import 'package:omniserv_mobile/modules/owner/ajustes_screen.dart';
import 'package:omniserv_mobile/modules/membership/mas_funciones_screen.dart';
import 'package:omniserv_mobile/modules/payments/transfer_qr.dart';
import 'package:omniserv_mobile/modules/help/manual_screen.dart';
import 'package:omniserv_mobile/modules/pos/corte_turno_screen.dart';
import 'package:omniserv_mobile/modules/agenda/mi_dia_screen.dart';
import 'package:omniserv_mobile/modules/kitchen/comanda_screen.dart';
import 'package:omniserv_mobile/modules/delivery/ruta_screen.dart';

class MasScreen extends StatelessWidget {
  const MasScreen({super.key, required this.onLogout});
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final user = state.user;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 40),
      children: [
        // Info del usuario
        if (user != null) ...[
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: OmniColors.ink,
                  borderRadius: BorderRadius.circular(2),
                ),
                child: Center(
                  child: Text(
                    user.name.isNotEmpty ? user.name[0].toUpperCase() : 'U',
                    style: GoogleFonts.plusJakartaSans(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 20,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(user.name, style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w800, fontSize: 15)),
                    Text(user.email, style: GoogleFonts.plusJakartaSans(fontSize: 12, color: OmniColors.muted)),
                    StatusPill(user.role.toUpperCase()),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Hairline(),
        ],

        const SizedBox(height: 8),

        // Turno actual
        if (state.shift != null) ...[
          _InfoRow(
            icon: Icons.point_of_sale,
            label: 'Turno abierto',
            value: 'Fondo ${money(state.shift!.openingAmount)} · Efectivo esperado ${money(state.shift!.expectedAmount)}',
            color: OmniColors.cash,
          ),
          const Hairline(),
        ],

        // Cada app aparece solo si su función está en la membresía (D.15).
        const _Section('Apps del negocio'),
        if (state.hasModule('pos')) ...[
          _NavRow(
            icon: Icons.lock_clock,
            title: 'Corte de turno',
            subtitle: 'Cuenta el cajón y cierra el turno',
            onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const CorteTurnoScreen())),
          ),
          const Hairline(),
        ],
        if (state.hasModule('agenda')) ...[
          _NavRow(
            icon: Icons.badge_outlined,
            title: 'Agenda del personal',
            subtitle: 'Siguiente cita, llegadas y huecos de hoy',
            onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const MiDiaScreen())),
          ),
          const Hairline(),
        ],
        if (state.hasModule('pos') && plantillaActual.muestraComanda) ...[
          _NavRow(
            icon: Icons.restaurant_menu,
            title: 'Comanda de cocina',
            subtitle: 'Platillos por mesa: preparando, listo, entregado',
            onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ComandaScreen())),
          ),
          const Hairline(),
        ],
        if ((state.hasModule('pos') || state.hasModule('inventory')) && plantillaActual.muestraRuta) ...[
          _NavRow(
            icon: Icons.local_shipping_outlined,
            title: 'Ruta de reparto',
            subtitle: 'Paradas del día y entregas',
            onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const RutaScreen())),
          ),
          const Hairline(),
        ],
        if (state.hasModule('pos')) ...[
          _NavRow(
            icon: Icons.qr_code_2,
            title: 'Cobro por transferencia (QR)',
            subtitle: 'Tu CLABE y titular en un código QR',
            onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const TransferQrScreen(editable: true))),
          ),
          const Hairline(),
        ],
        const _Section('Administración'),
        if (state.hasModule('crm')) ...[
          _NavRow(
            icon: Icons.people_outline,
            title: 'Clientes',
            subtitle: '${state.customers.length} registrados',
            onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ClientesScreen())),
          ),
          const Hairline(),
        ],
        if (state.hasModule('inventory')) ...[
          _NavRow(
            icon: Icons.inventory_2_outlined,
            title: 'Inventario',
            subtitle: '${state.inventory.length} ítems · ${state.lowStock.length} en stock crítico',
            onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const InventarioScreen())),
          ),
          const Hairline(),
        ],
        if (state.hasModule('inventory')) ...[
          _NavRow(
            icon: Icons.store_outlined,
            title: 'Proveedores',
            subtitle: '${state.suppliers.length} registrados',
            onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ProveedoresScreen())),
          ),
          const Hairline(),
        ],
        _NavRow(
          icon: Icons.bar_chart,
          title: 'Reportes',
          subtitle: 'Ventas del día y semana',
          onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ReportesScreen())),
        ),
        const Hairline(),
        _NavRow(
          icon: Icons.settings_outlined,
          title: 'Ajustes',
          subtitle: 'Módulos, dispositivos y sesión',
          onTap: () => Navigator.of(context).push(MaterialPageRoute(
            builder: (_) => AjustesScreen(onLogout: onLogout),
          )),
        ),
        const Hairline(),
        _NavRow(
          icon: Icons.menu_book_outlined,
          title: 'Manual de usuario',
          subtitle: 'Cómo usar la app paso a paso',
          onTap: () => ManualScreen.open(context),
        ),
        const Hairline(),
        const SizedBox(height: 16),
        _MasFuncionesCard(available: state.membership.available.length),

        const SizedBox(height: 24),
        OutlinedButton.icon(
          onPressed: () async {
            final ok = await showDialog<bool>(
              context: context,
              builder: (ctx) => AlertDialog(
                backgroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                title: Text('Cerrar sesión', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w800)),
                content: const Text('¿Seguro que quieres cerrar sesión?'),
                actions: [
                  TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
                  FilledButton(
                    style: FilledButton.styleFrom(backgroundColor: OmniColors.rose),
                    onPressed: () => Navigator.pop(ctx, true),
                    child: const Text('Cerrar sesión'),
                  ),
                ],
              ),
            );
            if (ok == true && context.mounted) {
              await context.read<AppState>().logout();
              if (context.mounted) {
                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(builder: (_) => const ActivationScreen()),
                  (_) => false,
                );
              }
            }
          },
          icon: const Icon(Icons.logout, size: 16),
          label: const Text('Cerrar sesión'),
        ),
      ],
    );
  }
}

class _NavRow extends StatelessWidget {
  const _NavRow({required this.icon, required this.title, required this.subtitle, required this.onTap});
  final IconData icon;
  final String title, subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ListTile(
        contentPadding: EdgeInsets.zero,
        leading: Icon(icon, color: OmniColors.ink),
        title: Text(title, style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700, fontSize: 14)),
        subtitle: Text(subtitle, style: GoogleFonts.plusJakartaSans(fontSize: 12, color: OmniColors.muted)),
        trailing: const Icon(Icons.chevron_right, color: OmniColors.muted, size: 18),
        onTap: onTap,
      );
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.icon, required this.label, required this.value, this.color = OmniColors.ink});
  final IconData icon;
  final String label, value;
  final Color color;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: GoogleFonts.plusJakartaSans(fontSize: 12, fontWeight: FontWeight.w700, color: color)),
                  Text(value, style: GoogleFonts.plusJakartaSans(fontSize: 12, color: OmniColors.secondary)),
                ],
              ),
            ),
          ],
        ),
      );
}

class _Section extends StatelessWidget {
  const _Section(this.title);
  final String title;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 18, bottom: 4),
        child: Text(title.toUpperCase(),
            style: GoogleFonts.plusJakartaSans(fontSize: 12, fontWeight: FontWeight.w800, letterSpacing: 0.8, color: OmniColors.secondary)),
      );
}

/// Entrada a "Más funciones": lo que falta en la membresía y su precio (D.15).
class _MasFuncionesCard extends StatelessWidget {
  const _MasFuncionesCard({required this.available});
  final int available;

  @override
  Widget build(BuildContext context) => Material(
        color: OmniColors.ink,
        borderRadius: BorderRadius.circular(4),
        child: InkWell(
          key: const Key('mas_funciones'),
          borderRadius: BorderRadius.circular(4),
          onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const MasFuncionesScreen())),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                const Icon(Icons.add_circle_outline, color: Colors.white),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Más funciones',
                          style: GoogleFonts.plusJakartaSans(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 15)),
                      Text(
                        available == 0
                            ? 'Tu membresía tiene todo. Aquí puedes quitar lo que no uses.'
                            : '$available disponible(s) para agregar a tu membresía, con su precio.',
                        style: GoogleFonts.plusJakartaSans(color: Colors.white70, fontSize: 12),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right, color: Colors.white),
              ],
            ),
          ),
        ),
      );
}
