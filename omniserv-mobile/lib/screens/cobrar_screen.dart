import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/omni_theme.dart';
import '../widgets/widgets.dart';

class _Item {
  const _Item(this.name, this.kind, this.price);
  final String name;
  final String kind;
  final String price;
}

const _catalog = [
  _Item('Corte de Cabello Premium', 'SERVICIO', '\$250.00'),
  _Item('Shampoo Hidratante 250ml', 'PRODUCTO', '\$180.00'),
  _Item('Barba', 'SERVICIO', '\$120.00'),
  _Item('Tinte', 'SERVICIO', '\$450.00'),
];

class CobrarScreen extends StatelessWidget {
  const CobrarScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final mono = Theme.of(context).extension<OmniTokens>()!.mono;
    return Column(
      children: [
        Expanded(
          child: ColoredBox(
            color: OmniColors.paper,
            child: GridView.builder(
              padding: const EdgeInsets.all(12),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 1.15,
              ),
              itemCount: _catalog.length,
              itemBuilder: (context, i) {
                final it = _catalog[i];
                return DecoratedBox(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    border: Border.all(color: OmniColors.ink, width: 2),
                    borderRadius: BorderRadius.circular(2),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(it.kind, style: GoogleFonts.plusJakartaSans(fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 1.2, color: OmniColors.muted)),
                        const Spacer(),
                        Text(it.name, style: GoogleFonts.plusJakartaSans(fontSize: 15, fontWeight: FontWeight.w800, height: 1.2)),
                        const SizedBox(height: 8),
                        Text(it.price, style: mono.copyWith(fontSize: 16, fontWeight: FontWeight.w800)),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        DecoratedBox(
          decoration: const BoxDecoration(
            color: OmniColors.ticket,
            border: Border(top: BorderSide(color: OmniColors.ink, width: 2)),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('TICKET', style: mono.copyWith(fontSize: 12, fontWeight: FontWeight.w800, letterSpacing: 1.6)),
                    Text('0 líneas', style: mono.copyWith(fontSize: 12, fontWeight: FontWeight.w800)),
                  ],
                ),
                const SizedBox(height: 8),
                const Hairline(),
                const EmptyHint('Toca un ítem para agregarlo.'),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text('A COBRAR', style: mono.copyWith(fontSize: 11, letterSpacing: 1)),
                    Text('\$0.00', style: mono.copyWith(fontSize: 32, fontWeight: FontWeight.w800, letterSpacing: -1)),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton(
                        style: FilledButton.styleFrom(backgroundColor: OmniColors.cash, minimumSize: const Size(0, 56)),
                        onPressed: () {},
                        child: const Text('Efectivo'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: FilledButton(
                        style: FilledButton.styleFrom(minimumSize: const Size(0, 56)),
                        onPressed: () {},
                        child: const Text('Tarjeta'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
