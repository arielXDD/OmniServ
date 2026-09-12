import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/omni_theme.dart';
import '../widgets/widgets.dart';

class HoyScreen extends StatelessWidget {
  const HoyScreen({super.key, required this.onCobrar});
  final VoidCallback onCobrar;

  @override
  Widget build(BuildContext context) {
    final mono = Theme.of(context).extension<OmniTokens>()!.mono;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
      children: [
        const Kicker('Caja cerrada'),
        const SizedBox(height: 4),
        Text('No se puede cobrar todavía', style: GoogleFonts.plusJakartaSans(fontSize: 24, fontWeight: FontWeight.w800, color: OmniColors.rose, height: 1.15)),
        const SizedBox(height: 6),
        Text('Abre turno con el fondo del día. El servidor valida cada venta.', style: GoogleFonts.plusJakartaSans(fontSize: 13, color: OmniColors.secondary)),
        const SizedBox(height: 14),
        Row(
          children: [
            FilledButton(onPressed: onCobrar, child: const Text('Abrir turno')),
            const SizedBox(width: 8),
            OutlinedButton(onPressed: onCobrar, child: const Text('Ver POS')),
          ],
        ),
        const SizedBox(height: 18),
        const Hairline(),
        const SizedBox(height: 12),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: OmniColors.roseBg,
            border: Border.all(color: OmniColors.roseBorder),
            borderRadius: BorderRadius.circular(2),
          ),
          child: Text('No hay turno de caja. No se puede cobrar.', style: GoogleFonts.plusJakartaSans(fontSize: 13, fontWeight: FontWeight.w600, color: OmniColors.rose)),
        ),
        const SizedBox(height: 18),
        const Hairline(),
        const SizedBox(height: 16),
        _stat('Hoy cobrado', '\$0.00', '0 tickets', mono),
        const Hairline(),
        _stat('Siguiente cita', '—', 'Nada pendiente hoy', mono),
        const Hairline(),
        _stat('Caja (efectivo)', '—', 'sin turno', mono),
        const SizedBox(height: 18),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Agenda de hoy', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w800, fontSize: 14)),
            OutlinedButton(onPressed: () {}, child: const Text('Abrir agenda')),
          ],
        ),
        const EmptyHint('No hay citas para hoy.'),
        const Hairline(),
        const SizedBox(height: 12),
        Text('Últimos tickets', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w800, fontSize: 14)),
        const EmptyHint('Aún no hay ventas hoy.'),
      ],
    );
  }

  Widget _stat(String label, String value, String hint, TextStyle mono) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label.toUpperCase(), style: GoogleFonts.plusJakartaSans(fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 0.8, color: OmniColors.muted)),
          const SizedBox(height: 4),
          Text(value, style: mono.copyWith(fontSize: 22, fontWeight: FontWeight.w800)),
          Text(hint, style: GoogleFonts.plusJakartaSans(fontSize: 12, color: OmniColors.secondary)),
        ],
      ),
    );
  }
}
