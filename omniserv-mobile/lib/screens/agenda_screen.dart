import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/omni_theme.dart';
import '../widgets/widgets.dart';

class AgendaScreen extends StatelessWidget {
  const AgendaScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
      children: [
        Text('Agenda', style: GoogleFonts.plusJakartaSans(fontSize: 20, fontWeight: FontWeight.w800)),
        const SizedBox(height: 4),
        Text('Turnos del tenant. El cobro se hace en POS.', style: GoogleFonts.plusJakartaSans(fontSize: 13, color: OmniColors.secondary)),
        const SizedBox(height: 16),
        const Hairline(),
        const SizedBox(height: 16),
        Text('Nueva cita', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700, fontSize: 16)),
        const SizedBox(height: 10),
        const TextField(decoration: InputDecoration(labelText: 'Cliente / nota')),
        const SizedBox(height: 10),
        DropdownButtonFormField<String>(
          initialValue: 'corte',
          decoration: const InputDecoration(labelText: 'Servicio'),
          items: const [
            DropdownMenuItem(value: 'corte', child: Text('Corte de Cabello Premium')),
            DropdownMenuItem(value: 'barba', child: Text('Barba')),
          ],
          onChanged: (_) {},
        ),
        const SizedBox(height: 12),
        FilledButton(onPressed: () {}, child: const Text('Confirmar cita')),
        const SizedBox(height: 24),
        const Hairline(),
        const SizedBox(height: 12),
        Text('Programadas', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700, fontSize: 16)),
        const EmptyHint('No hay citas.'),
      ],
    );
  }
}
