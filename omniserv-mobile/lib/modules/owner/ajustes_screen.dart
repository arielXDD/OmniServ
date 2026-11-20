import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:omniserv_mobile/core/net/api_client.dart';
import 'package:omniserv_mobile/modules/owner/app_state.dart';
import 'package:omniserv_mobile/shared/theme/omni_theme.dart';
import 'package:omniserv_mobile/shared/utils/format.dart';
import 'package:omniserv_mobile/shared/widgets/widgets.dart';
import 'package:omniserv_mobile/shared/appearance.dart';
import 'package:omniserv_mobile/modules/activation/activation_screen.dart';

class AjustesScreen extends StatelessWidget {
  const AjustesScreen({super.key, required this.onLogout});
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final user = state.user;
    final shift = state.shift;

    return Scaffold(
      backgroundColor: OmniColors.canvas,
      appBar: AppBar(
        title: const Text('Ajustes'),
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, thickness: 1, color: OmniColors.dividerStrong),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
        children: [
          // Info del negocio
          const Kicker('Cuenta'),
          const SizedBox(height: 12),
          if (user != null) ...[
            _InfoTile(label: 'Nombre', value: user.name),
            const Hairline(),
            _InfoTile(label: 'Correo', value: user.email),
            const Hairline(),
            _InfoTile(label: 'Rol', value: user.role.toUpperCase()),
            const Hairline(),
            _InfoTile(label: 'Tenant ID', value: '${user.tenantId.substring(0, 8)}...'),
          ],

          const SizedBox(height: 24),
          const Kicker('Turno de caja'),
          const SizedBox(height: 12),
          if (shift == null)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: OmniColors.roseBg,
                border: Border.all(color: OmniColors.roseBorder),
                borderRadius: BorderRadius.circular(2),
              ),
              child: const Text('No hay turno abierto.', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: OmniColors.rose)),
            )
          else ...[
            _InfoTile(label: 'Fondo inicial', value: money(shift.openingAmount)),
            const Hairline(),
            _InfoTile(label: 'Efectivo esperado', value: money(shift.expectedAmount)),
            const Hairline(),
            _InfoTile(label: 'Estado', value: 'ABIERTO'),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: OmniColors.ink,
                side: const BorderSide(color: OmniColors.dividerStrong),
              ),
              onPressed: () async {
                final err = await state.openCashDrawer();
                if (context.mounted) {
                  if (err != null) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(err), backgroundColor: OmniColors.rose),
                    );
                  } else {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Apertura de cajón registrada en auditoría'),
                        backgroundColor: OmniColors.cash,
                      ),
                    );
                  }
                }
              },
              icon: const Icon(Icons.point_of_sale, size: 16),
              label: const Text('Abrir cajón de dinero (Auditado)'),
            ),
          ],

          const SizedBox(height: 24),
          const Kicker('Conexión'),
          const SizedBox(height: 12),
          InkWell(
            onTap: () async {
              final ctrl = TextEditingController(text: api.baseUrl);
              final newUrl = await showDialog<String>(
                context: context,
                builder: (ctx) => AlertDialog(
                  backgroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                  title: Text('Servidor API', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w800)),
                  content: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Ingresa la IP de tu PC en la red local (ej: http://192.168.2.81:8080):',
                        style: TextStyle(fontSize: 12, color: OmniColors.secondary),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: ctrl,
                        decoration: const InputDecoration(
                          hintText: 'http://192.168.2.81:8080',
                          contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        ),
                      ),
                    ],
                  ),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
                    FilledButton(onPressed: () => Navigator.pop(ctx, ctrl.text.trim()), child: const Text('Guardar')),
                  ],
                ),
              );
              if (newUrl != null && newUrl.isNotEmpty && context.mounted) {
                final appState = context.read<AppState>();
                final messenger = ScaffoldMessenger.of(context);
                await api.setBaseUrl(newUrl);
                await appState.loadAll();
                messenger.showSnackBar(
                  SnackBar(
                    content: Text('Servidor actualizado a: ${api.baseUrl}'),
                    backgroundColor: OmniColors.cash,
                  ),
                );
              }
            },
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('API Base URL', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: OmniColors.secondary)),
                    const SizedBox(height: 4),
                    Text(api.baseUrl, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: OmniColors.ink)),
                  ],
                ),
                const Icon(Icons.edit_outlined, size: 18, color: OmniColors.muted),
              ],
            ),
          ),
          const Hairline(),
          _InfoTile(label: 'Versión de app', value: '1.0.0+1'),

          const SizedBox(height: 24),
          const Kicker('Apariencia'),
          const SizedBox(height: 4),
          const _AppearanceSwitches(),

          const SizedBox(height: 24),
          const Kicker('Sesión'),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(foregroundColor: OmniColors.rose, side: const BorderSide(color: OmniColors.roseBorder)),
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
      ),
    );
  }
}

class _InfoTile extends StatelessWidget {
  const _InfoTile({required this.label, required this.value});
  final String label, value;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: GoogleFonts.plusJakartaSans(fontSize: 13, fontWeight: FontWeight.w600, color: OmniColors.secondary)),
            Text(value, style: GoogleFonts.plusJakartaSans(fontSize: 13, fontWeight: FontWeight.w700)),
          ],
        ),
      );
}

/// Letra más grande y vibración al tocar; se guardan en este teléfono.
class _AppearanceSwitches extends StatelessWidget {
  const _AppearanceSwitches();

  @override
  Widget build(BuildContext context) {
    final look = context.watch<Appearance>();
    return Column(
      children: [
        SwitchListTile.adaptive(
          contentPadding: EdgeInsets.zero,
          title: const Text('Letra más grande', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
          subtitle: const Text('Agranda los textos de toda la app', style: TextStyle(fontSize: 12)),
          value: look.bigText,
          activeThumbColor: OmniColors.ink,
          onChanged: look.setBigText,
        ),
        const Hairline(),
        SwitchListTile.adaptive(
          contentPadding: EdgeInsets.zero,
          title: const Text('Vibrar al tocar', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
          subtitle: const Text('Respuesta corta al tocar botones y opciones', style: TextStyle(fontSize: 12)),
          value: look.haptics,
          activeThumbColor: OmniColors.ink,
          onChanged: look.setHaptics,
        ),
      ],
    );
  }
}
