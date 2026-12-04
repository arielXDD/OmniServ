import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:omniserv_mobile/modules/owner/app_state.dart';
import 'package:omniserv_mobile/shared/theme/omni_theme.dart';

/// Plantilla "Ruta de reparto": paradas del día en orden, qué llevar, nota de la puerta
/// y marcar entregado. Pensada para quien va en la calle.
// shortcut: la ruta vive en este teléfono (SharedPreferences); para que el negocio la arme y la
// vea en el panel web hace falta una tabla de entregas en la API.
class RutaScreen extends StatefulWidget {
  const RutaScreen({super.key});

  @override
  State<RutaScreen> createState() => _RutaScreenState();
}

class _RutaScreenState extends State<RutaScreen> {
  static const _key = 'delivery_stops_v1';
  List<Map<String, dynamic>> _stops = [];

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) {
      final raw = p.getString(_key);
      if (raw != null && mounted) setState(() => _stops = (jsonDecode(raw) as List).cast<Map<String, dynamic>>());
    });
  }

  Future<void> _save() async => (await SharedPreferences.getInstance()).setString(_key, jsonEncode(_stops));

  Future<void> _nueva() async {
    final customers = context.read<AppState>().customers;
    TextEditingController? who;
    final where = TextEditingController();
    final what = TextEditingController();
    final note = TextEditingController();
    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + MediaQuery.of(ctx).viewInsets.bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Nueva parada', style: GoogleFonts.plusJakartaSans(fontSize: 18, fontWeight: FontWeight.w800)),
            Autocomplete<String>(
              optionsBuilder: (v) => customers
                  .map((c) => c.fullName)
                  .where((n) => n.toLowerCase().contains(v.text.toLowerCase())),
              fieldViewBuilder: (_, ctrl, focus, _) {
                who = ctrl;
                return TextField(controller: ctrl, focusNode: focus, decoration: const InputDecoration(labelText: 'Cliente'));
              },
            ),
            TextField(controller: where, decoration: const InputDecoration(labelText: 'Dirección')),
            TextField(controller: what, decoration: const InputDecoration(labelText: 'Qué se entrega (ej. 2 garrafones)')),
            TextField(controller: note, decoration: const InputDecoration(labelText: 'Nota de la puerta (ej. portón azul)')),
            const SizedBox(height: 16),
            FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Agregar a la ruta'),
            ),
          ],
        ),
      ),
    );
    final name = who?.text.trim() ?? '';
    if (ok != true || (name.isEmpty && where.text.trim().isEmpty)) return;
    setState(() => _stops.add({
          'id': DateTime.now().microsecondsSinceEpoch.toString(),
          'who': name.isEmpty ? 'Cliente' : name,
          'where': where.text.trim(),
          'what': what.text.trim(),
          'note': note.text.trim(),
          'done': false,
        }));
    _save();
  }

  @override
  Widget build(BuildContext context) {
    final done = _stops.where((s) => s['done'] == true).length;
    return Scaffold(
      backgroundColor: OmniColors.canvas,
      appBar: AppBar(
        title: const Text('Ruta de reparto'),
        actions: [
          if (done > 0)
            TextButton(
              onPressed: () {
                setState(() => _stops.removeWhere((s) => s['done'] == true));
                _save();
              },
              child: const Text('Quitar entregadas'),
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _nueva,
        icon: const Icon(Icons.add_location_alt),
        label: const Text('Nueva parada'),
      ),
      body: _stops.isEmpty
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text('Sin paradas. Toca "Nueva parada" para armar la ruta del día.', textAlign: TextAlign.center),
              ),
            )
          : Column(
              children: [
                LinearProgressIndicator(value: done / _stops.length, minHeight: 6, color: OmniColors.cash),
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text('$done de ${_stops.length} entregadas · mantén presionada una parada para moverla',
                      style: const TextStyle(color: OmniColors.secondary)),
                ),
                Expanded(
                  child: ReorderableListView.builder(
                    padding: const EdgeInsets.fromLTRB(12, 0, 12, 96),
                    itemCount: _stops.length,
                    onReorderItem: (a, b) {
                      setState(() => _stops.insert(b, _stops.removeAt(a)));
                      _save();
                    },
                    itemBuilder: (_, i) {
                      final s = _stops[i];
                      final isDone = s['done'] == true;
                      return Card(
                        key: ValueKey(s['id']),
                        color: isDone ? const Color(0xFFF0FDF4) : null,
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: isDone ? OmniColors.cash : OmniColors.ink,
                            child: isDone
                                ? const Icon(Icons.check, color: Colors.white)
                                : Text('${i + 1}', style: const TextStyle(color: Colors.white)),
                          ),
                          title: Text(s['who'],
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                decoration: isDone ? TextDecoration.lineThrough : null,
                              )),
                          subtitle: Text([
                            s['where'],
                            if ((s['what'] as String).isNotEmpty) 'Lleva: ${s['what']}',
                            if ((s['note'] as String).isNotEmpty) 'Nota: ${s['note']}',
                          ].where((x) => (x as String).isNotEmpty).join('\n')),
                          isThreeLine: true,
                          trailing: IconButton(
                            tooltip: isDone ? 'Marcar pendiente' : 'Marcar entregado',
                            icon: Icon(isDone ? Icons.undo : Icons.local_shipping, color: isDone ? OmniColors.secondary : OmniColors.cash),
                            onPressed: () {
                              setState(() => s['done'] = !isDone);
                              _save();
                            },
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
    );
  }
}
