import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:omniserv_mobile/modules/owner/app_state.dart';
import 'package:omniserv_mobile/shared/theme/omni_theme.dart';

/// Plantilla "Comanda de cocina": tickets por mesa que pasan de En preparación → Listo → Entregado.
// shortcut: las comandas viven en este teléfono (SharedPreferences); para compartirlas entre
// meseros y cocina en varios teléfonos hace falta una tabla y endpoints en la API.
class ComandaScreen extends StatefulWidget {
  const ComandaScreen({super.key});

  @override
  State<ComandaScreen> createState() => _ComandaScreenState();
}

const _estados = ['preparando', 'listo', 'entregado'];
const _nombres = {'preparando': 'En preparación', 'listo': 'Listo para servir', 'entregado': 'Entregado'};
const _colores = {'preparando': OmniColors.warnInk, 'listo': OmniColors.cash, 'entregado': OmniColors.secondary};

class _ComandaScreenState extends State<ComandaScreen> {
  static const _key = 'kitchen_tickets_v1';
  List<Map<String, dynamic>> _tickets = [];
  Timer? _tick;

  @override
  void initState() {
    super.initState();
    _load();
    // Refresca los "minutos en cola" cada 30 s.
    _tick = Timer.periodic(const Duration(seconds: 30), (_) => setState(() {}));
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    final raw = (await SharedPreferences.getInstance()).getString(_key);
    if (raw == null || !mounted) return;
    setState(() => _tickets = (jsonDecode(raw) as List).cast<Map<String, dynamic>>());
  }

  Future<void> _save() async =>
      (await SharedPreferences.getInstance()).setString(_key, jsonEncode(_tickets));

  void _advance(Map<String, dynamic> t) {
    final i = _estados.indexOf(t['estado'] as String);
    setState(() => t['estado'] = _estados[(i + 1).clamp(0, _estados.length - 1)]);
    _save();
  }

  void _clearDelivered() {
    setState(() => _tickets.removeWhere((t) => t['estado'] == 'entregado'));
    _save();
  }

  Future<void> _nueva() async {
    final catalog = context.read<AppState>().catalog.where((c) => c.isActive).toList();
    final mesa = TextEditingController();
    final nota = TextEditingController();
    TextEditingController? platillo;
    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + MediaQuery.of(ctx).viewInsets.bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Nueva comanda', style: GoogleFonts.plusJakartaSans(fontSize: 18, fontWeight: FontWeight.w800)),
            TextField(controller: mesa, decoration: const InputDecoration(labelText: 'Mesa (ej. 4 o Barra)')),
            Autocomplete<String>(
              optionsBuilder: (v) => catalog
                  .map((c) => c.name)
                  .where((n) => n.toLowerCase().contains(v.text.toLowerCase())),
              fieldViewBuilder: (_, ctrl, focus, _) {
                platillo = ctrl;
                return TextField(controller: ctrl, focusNode: focus, decoration: const InputDecoration(labelText: 'Platillo'));
              },
            ),
            TextField(controller: nota, decoration: const InputDecoration(labelText: 'Nota (ej. sin cebolla)')),
            const SizedBox(height: 16),
            FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Mandar a cocina'),
            ),
          ],
        ),
      ),
    );
    final dish = platillo?.text.trim() ?? '';
    if (ok != true || dish.isEmpty) return;
    setState(() => _tickets.add({
          'id': DateTime.now().microsecondsSinceEpoch.toString(),
          'mesa': mesa.text.trim().isEmpty ? 'Mostrador' : mesa.text.trim(),
          'platillo': dish,
          'nota': nota.text.trim(),
          'estado': 'preparando',
          'creado': DateTime.now().toIso8601String(),
        }));
    _save();
  }

  @override
  Widget build(BuildContext context) {
    final orden = [..._tickets]..sort((a, b) {
        final e = _estados.indexOf(a['estado']).compareTo(_estados.indexOf(b['estado']));
        return e != 0 ? e : (a['creado'] as String).compareTo(b['creado'] as String);
      });
    return Scaffold(
      backgroundColor: OmniColors.canvas,
      appBar: AppBar(
        title: const Text('Comanda de cocina'),
        actions: [
          if (_tickets.any((t) => t['estado'] == 'entregado'))
            TextButton(onPressed: _clearDelivered, child: const Text('Limpiar entregados')),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _nueva,
        icon: const Icon(Icons.add),
        label: const Text('Nueva comanda'),
      ),
      body: orden.isEmpty
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text('No hay comandas. Toca "Nueva comanda" para mandar un platillo a cocina.', textAlign: TextAlign.center),
              ),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
              children: [
                for (final t in orden)
                  Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(color: OmniColors.ink, borderRadius: BorderRadius.circular(6)),
                              child: Text('Mesa ${t['mesa']}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                            ),
                            const Spacer(),
                            const Icon(Icons.schedule, size: 14, color: OmniColors.secondary),
                            Text(' ${DateTime.now().difference(DateTime.parse(t['creado'])).inMinutes} min',
                                style: const TextStyle(color: OmniColors.secondary)),
                          ]),
                          const SizedBox(height: 8),
                          Text(t['platillo'], style: GoogleFonts.plusJakartaSans(fontSize: 18, fontWeight: FontWeight.w800)),
                          if ((t['nota'] as String).isNotEmpty)
                            Text('Nota: ${t['nota']}', style: const TextStyle(color: OmniColors.rose, fontWeight: FontWeight.w600)),
                          const SizedBox(height: 10),
                          FilledButton(
                            style: FilledButton.styleFrom(
                              backgroundColor: _colores[t['estado']],
                              minimumSize: const Size.fromHeight(44),
                            ),
                            onPressed: t['estado'] == 'entregado' ? null : () => _advance(t),
                            child: Text(t['estado'] == 'preparando'
                                ? 'En preparación · tocar cuando esté listo'
                                : t['estado'] == 'listo'
                                    ? 'Listo · tocar al servirlo'
                                    : _nombres['entregado']!),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
    );
  }
}
