import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import 'package:omniserv_mobile/modules/owner/app_state.dart';
import 'package:omniserv_mobile/shared/models/models.dart';
import 'package:omniserv_mobile/shared/theme/omni_theme.dart';

/// Plantilla "Agenda del personal": el día de cada persona, con su siguiente cita,
/// los huecos libres y el botón para marcar que el cliente ya llegó.
class MiDiaScreen extends StatefulWidget {
  const MiDiaScreen({super.key});

  @override
  State<MiDiaScreen> createState() => _MiDiaScreenState();
}

class _MiDiaScreenState extends State<MiDiaScreen> {
  String? _staff; // null = todo el personal

  static const _activas = {'scheduled', 'pending', 'confirmed', 'in_progress'};

  DateTime? _at(Appointment a) => DateTime.tryParse(a.scheduledStart)?.toLocal();
  String _hm(DateTime t) => '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  Future<void> _set(Appointment a, String status, String ok) async {
    final err = await context.read<AppState>().updateAppointmentStatus(a.id, status);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(err ?? ok),
      backgroundColor: err == null ? OmniColors.cash : OmniColors.rose,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final today = state.todayAppointments;
    final staff = {for (final a in today) a.staffName}.toList()..sort();
    final list = today.where((a) => _staff == null || a.staffName == _staff).toList();
    final next = list.where((a) => _activas.contains(a.status)).firstOrNull;

    final rows = <Widget>[];
    DateTime? prev;
    for (final a in list) {
      final t = _at(a);
      // shortcut: las citas no traen duración; se marca hueco si hay más de 1 h entre inicios.
      if (prev != null && t != null && t.difference(prev).inMinutes > 60) {
        rows.add(_Hueco('${_hm(prev.add(const Duration(hours: 1)))} – ${_hm(t)}'));
      }
      rows.add(_cita(a, t));
      if (t != null) prev = t;
    }

    return Scaffold(
      backgroundColor: OmniColors.canvas,
      appBar: AppBar(title: const Text('Agenda del personal')),
      body: RefreshIndicator(
        onRefresh: state.loadAll,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            if (staff.length > 1)
              Wrap(
                spacing: 8,
                children: [
                  ChoiceChip(label: const Text('Todos'), selected: _staff == null, onSelected: (_) => setState(() => _staff = null)),
                  for (final s in staff)
                    ChoiceChip(label: Text(s), selected: _staff == s, onSelected: (_) => setState(() => _staff = s)),
                ],
              ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(color: OmniColors.ink, borderRadius: BorderRadius.circular(12)),
              child: next == null
                  ? Text('No quedan citas pendientes hoy.', style: GoogleFonts.plusJakartaSans(color: Colors.white, fontSize: 16))
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('SIGUIENTE CITA', style: GoogleFonts.plusJakartaSans(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.w700)),
                        Text(_at(next) == null ? '—' : _hm(_at(next)!),
                            style: GoogleFonts.plusJakartaSans(color: Colors.white, fontSize: 40, fontWeight: FontWeight.w800)),
                        Text('${next.customerName ?? 'Cliente'} · con ${next.staffName}',
                            style: GoogleFonts.plusJakartaSans(color: Colors.white, fontSize: 15)),
                        if (next.notes.isNotEmpty) Text(next.notes, style: const TextStyle(color: Colors.white70)),
                        if (next.status != 'in_progress') ...[
                          const SizedBox(height: 12),
                          FilledButton.icon(
                            style: FilledButton.styleFrom(backgroundColor: OmniColors.cash, minimumSize: const Size.fromHeight(48)),
                            onPressed: () => _set(next, 'in_progress', 'Llegada registrada'),
                            icon: const Icon(Icons.how_to_reg),
                            label: const Text('El cliente ya llegó'),
                          ),
                        ],
                      ],
                    ),
            ),
            const SizedBox(height: 16),
            Text('Hoy (${list.length} citas)', style: GoogleFonts.plusJakartaSans(fontSize: 16, fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            if (list.isEmpty) const Text('Sin citas para hoy.', style: TextStyle(color: OmniColors.secondary)),
            ...rows,
          ],
        ),
      ),
    );
  }

  Widget _cita(Appointment a, DateTime? t) {
    const labels = {
      'scheduled': ('Agendada', OmniColors.secondary),
      'pending': ('Agendada', OmniColors.secondary),
      'confirmed': ('Confirmada', OmniColors.xfer),
      'in_progress': ('En atención', OmniColors.warnInk),
      'completed': ('Atendida', OmniColors.cash),
      'cancelled': ('Cancelada', OmniColors.rose),
      'no_show': ('No vino', OmniColors.rose),
    };
    final (label, color) = labels[a.status] ?? (a.status, OmniColors.secondary);
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: Text(t == null ? '—' : _hm(t), style: GoogleFonts.jetBrainsMono(fontWeight: FontWeight.w700, fontSize: 15)),
        title: Text(a.customerName ?? 'Cliente'),
        subtitle: Text('${a.staffName}${a.notes.isEmpty ? '' : ' · ${a.notes}'}\n$label', style: TextStyle(color: color)),
        isThreeLine: true,
        trailing: switch (a.status) {
          'in_progress' => IconButton(
              tooltip: 'Marcar atendida',
              icon: const Icon(Icons.task_alt, color: OmniColors.cash),
              onPressed: () => _set(a, 'completed', 'Cita atendida'),
            ),
          'scheduled' || 'pending' || 'confirmed' => IconButton(
              tooltip: 'El cliente ya llegó',
              icon: const Icon(Icons.how_to_reg),
              onPressed: () => _set(a, 'in_progress', 'Llegada registrada'),
            ),
          _ => null,
        },
      ),
    );
  }
}

class _Hueco extends StatelessWidget {
  const _Hueco(this.range);
  final String range;

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          border: Border.all(color: OmniColors.cash.withValues(alpha: 0.5)),
          borderRadius: BorderRadius.circular(8),
          color: OmniColors.cash.withValues(alpha: 0.06),
        ),
        child: Row(children: [
          const Icon(Icons.event_available, color: OmniColors.cash, size: 18),
          const SizedBox(width: 8),
          Text('Libre $range', style: const TextStyle(color: OmniColors.cash, fontWeight: FontWeight.w700)),
        ]),
      );
}
