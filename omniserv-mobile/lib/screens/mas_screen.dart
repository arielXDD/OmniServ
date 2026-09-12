import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/omni_theme.dart';
import '../widgets/widgets.dart';

class MasScreen extends StatelessWidget {
  const MasScreen({super.key, required this.onLogout});
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
      children: [
        Text('Más', style: GoogleFonts.plusJakartaSans(fontSize: 20, fontWeight: FontWeight.w800)),
        Text('Mismos módulos que la web. Aquí llega el contrato de sync.', style: GoogleFonts.plusJakartaSans(fontSize: 13, color: OmniColors.secondary)),
        const SizedBox(height: 16),
        const Hairline(),
        _row(Icons.people_outline, 'Clientes', 'Fichas y historial'),
        const Hairline(),
        _row(Icons.inventory_2_outlined, 'Inventario', 'Stock y proveedores'),
        const Hairline(),
        _row(Icons.bar_chart, 'Reportes', 'Agregados, no para cobrar'),
        const Hairline(),
        _row(Icons.settings_outlined, 'Ajustes', 'Módulos, MFA, dispositivos'),
        const Hairline(),
        const SizedBox(height: 20),
        OutlinedButton.icon(
          onPressed: onLogout,
          icon: const Icon(Icons.logout, size: 16),
          label: const Text('Cerrar sesión'),
        ),
      ],
    );
  }

  Widget _row(IconData icon, String title, String sub) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon, color: OmniColors.ink),
      title: Text(title, style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700, fontSize: 14)),
      subtitle: Text(sub, style: GoogleFonts.plusJakartaSans(fontSize: 12, color: OmniColors.muted)),
      trailing: const Icon(Icons.chevron_right, color: OmniColors.muted, size: 18),
      onTap: () {},
    );
  }
}
