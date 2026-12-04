import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import 'package:omniserv_mobile/modules/owner/app_state.dart';
import 'package:omniserv_mobile/shared/theme/omni_theme.dart';
import 'package:omniserv_mobile/shared/utils/format.dart';

/// Plantilla "Corte de turno": el encargado cuenta el cajón por denominación, lo compara
/// con lo que espera el sistema y cierra el turno con la diferencia a la vista.
class CorteTurnoScreen extends StatefulWidget {
  const CorteTurnoScreen({super.key});

  @override
  State<CorteTurnoScreen> createState() => _CorteTurnoScreenState();
}

const _denominaciones = <double>[1000, 500, 200, 100, 50, 20, 10, 5, 2, 1, 0.5];

class _CorteTurnoScreenState extends State<CorteTurnoScreen> {
  final _count = {for (final d in _denominaciones) d: 0};
  bool _closing = false;

  double get _total => _count.entries.fold(0, (s, e) => s + e.key * e.value);

  Future<void> _close(double expected) async {
    final diff = _total - expected;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('¿Cerrar el turno?'),
        content: Text('Contado: ${money(_total)}\nEsperado: ${money(expected)}\n'
            'Diferencia: ${diff >= 0 ? '+' : ''}${money(diff)}'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Seguir contando')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Cerrar turno')),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => _closing = true);
    final err = await context.read<AppState>().closeShift(_total);
    if (!mounted) return;
    setState(() => _closing = false);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(err ?? 'Turno cerrado con ${money(_total)}'),
      backgroundColor: err == null ? OmniColors.cash : OmniColors.rose,
    ));
    if (err == null) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final shift = context.watch<AppState>().shift;
    return Scaffold(
      backgroundColor: OmniColors.canvas,
      appBar: AppBar(title: const Text('Corte de turno')),
      body: shift == null
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text('No hay un turno abierto. Ábrelo en "Cobrar" para hacer el corte al final del día.',
                    textAlign: TextAlign.center),
              ),
            )
          : _body(shift.expectedAmount),
    );
  }

  Widget _body(double expected) {
    final diff = _total - expected;
    final color = diff.abs() < 0.01 ? OmniColors.cash : (diff > 0 ? OmniColors.warnInk : OmniColors.rose);
    return Column(
      children: [
        Container(
          width: double.infinity,
          color: OmniColors.ink,
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('CONTADO EN EL CAJÓN', style: GoogleFonts.plusJakartaSans(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.w700)),
              Text(money(_total), style: GoogleFonts.plusJakartaSans(color: Colors.white, fontSize: 36, fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              Text('El sistema espera ${money(expected)} en efectivo', style: const TextStyle(color: Colors.white70)),
            ],
          ),
        ),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          color: color.withValues(alpha: 0.1),
          child: Text(
            diff.abs() < 0.01
                ? 'Cuadra exacto'
                : diff > 0
                    ? 'Sobran ${money(diff)}'
                    : 'Faltan ${money(-diff)}',
            style: GoogleFonts.plusJakartaSans(color: color, fontWeight: FontWeight.w800, fontSize: 16),
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
            children: [
              const Text('Toca + y − por cada billete o moneda que cuentes.', style: TextStyle(color: OmniColors.secondary)),
              for (final d in _denominaciones)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 90,
                        child: Text(money(d), style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700, fontSize: 16)),
                      ),
                      IconButton.outlined(
                        tooltip: 'Quitar uno de ${money(d)}',
                        onPressed: _count[d]! > 0 ? () => setState(() => _count[d] = _count[d]! - 1) : null,
                        icon: const Icon(Icons.remove),
                      ),
                      SizedBox(
                        width: 44,
                        child: Text('${_count[d]}', textAlign: TextAlign.center, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                      ),
                      IconButton.filled(
                        tooltip: 'Agregar uno de ${money(d)}',
                        onPressed: () => setState(() => _count[d] = _count[d]! + 1),
                        icon: const Icon(Icons.add),
                      ),
                      const Spacer(),
                      Text(money(d * _count[d]!), style: const TextStyle(color: OmniColors.secondary)),
                    ],
                  ),
                ),
            ],
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: FilledButton.icon(
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(54)),
              onPressed: _closing ? null : () => _close(expected),
              icon: const Icon(Icons.lock_clock),
              label: Text(_closing ? 'Cerrando…' : 'Cerrar turno con este conteo'),
            ),
          ),
        ),
      ],
    );
  }
}
