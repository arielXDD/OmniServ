import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:omniserv_mobile/shared/models/models.dart';
import 'package:omniserv_mobile/modules/owner/app_state.dart';
import 'package:omniserv_mobile/shared/theme/omni_theme.dart';
import 'package:omniserv_mobile/shared/utils/format.dart';
import 'package:omniserv_mobile/shared/widgets/widgets.dart';

class AgendaScreen extends StatefulWidget {
  const AgendaScreen({super.key});

  @override
  State<AgendaScreen> createState() => _AgendaScreenState();
}

class _AgendaScreenState extends State<AgendaScreen> {
  bool _showForm = false;
  bool _saving = false;
  String? _statusFilter;

  final _notesCtrl = TextEditingController();
  DateTime _selectedDate = DateTime.now().add(const Duration(hours: 1));
  String _selectedCustomerId = '';

  @override
  void dispose() {
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDateTime() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: const ColorScheme.light(primary: OmniColors.ink),
        ),
        child: child!,
      ),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_selectedDate),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: const ColorScheme.light(primary: OmniColors.ink),
        ),
        child: child!,
      ),
    );
    if (time == null) return;
    setState(() {
      _selectedDate = DateTime(date.year, date.month, date.day, time.hour, time.minute);
    });
  }

  Future<void> _save() async {
    if (_notesCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Escribe una nota para la cita')),
      );
      return;
    }
    setState(() => _saving = true);
    final state = context.read<AppState>();
    final err = await state.createAppointment(
      notes: _notesCtrl.text.trim(),
      scheduledStart: _selectedDate.toUtc().toIso8601String(),
      customerId: _selectedCustomerId,
    );
    if (!mounted) return;
    setState(() => _saving = false);
    if (err != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(err), backgroundColor: OmniColors.rose),
      );
    } else {
      _notesCtrl.clear();
      setState(() => _showForm = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('¡Cita agendada!'), backgroundColor: OmniColors.cash),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final appts = List<Appointment>.from(state.appointments)
      ..sort((a, b) => a.scheduledStart.compareTo(b.scheduledStart));
    final filteredAppts = _statusFilter == null
        ? appts
        // "Pendientes" incluye las citas recién agendadas ('scheduled', como las manda la API).
        : appts
            .where((a) => a.status == _statusFilter || (_statusFilter == 'pending' && a.status == 'scheduled'))
            .toList();

    return RefreshIndicator(
      color: OmniColors.ink,
      onRefresh: () => state.loadAll(),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 40),
        children: [
          // Header con botón Nueva cita
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Agenda', style: GoogleFonts.plusJakartaSans(fontSize: 20, fontWeight: FontWeight.w800)),
              FilledButton.icon(
                onPressed: () => setState(() => _showForm = !_showForm),
                icon: Icon(_showForm ? Icons.close : Icons.add, size: 16),
                label: Text(_showForm ? 'Cancelar' : 'Nueva cita'),
              ),
            ],
          ),
          Text(
            'Turnos del negocio. El cobro se hace en POS.',
            style: GoogleFonts.plusJakartaSans(fontSize: 13, color: OmniColors.secondary),
          ),

          const SizedBox(height: 16),
          const Hairline(),

          // Formulario nueva cita
          if (_showForm) ...[
            const SizedBox(height: 16),
            Text('Nueva cita', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w800, fontSize: 16)),
            const SizedBox(height: 12),

            const _FieldLabel('Nota / descripción'),
            const SizedBox(height: 6),
            TextField(
              controller: _notesCtrl,
              decoration: const InputDecoration(hintText: 'Ej. Corte y barba'),
              maxLines: 2,
            ),

            const SizedBox(height: 12),
            const _FieldLabel('Fecha y hora'),
            const SizedBox(height: 6),
            GestureDetector(
              onTap: _pickDateTime,
              child: InputDecorator(
                decoration: const InputDecoration(),
                child: Text(
                  '${dateShort(_selectedDate.toIso8601String())} · ${timeHm(_selectedDate.toIso8601String())}',
                  style: GoogleFonts.plusJakartaSans(fontSize: 14, fontWeight: FontWeight.w600),
                ),
              ),
            ),

            if (state.customers.isNotEmpty) ...[
              const SizedBox(height: 12),
              const _FieldLabel('Cliente (opcional)'),
              const SizedBox(height: 6),
              DropdownButtonFormField<String>(
                initialValue: _selectedCustomerId.isEmpty ? null : _selectedCustomerId,
                decoration: const InputDecoration(),
                hint: const Text('Sin cliente asignado'),
                items: state.customers
                    .map((c) => DropdownMenuItem(value: c.id, child: Text(c.fullName)))
                    .toList(),
                onChanged: (v) => setState(() => _selectedCustomerId = v ?? ''),
              ),
            ],

            const SizedBox(height: 16),
            FilledButton(
              onPressed: _saving ? null : _save,
              child: _saving
                  ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                  : const Text('Confirmar cita'),
            ),

            const SizedBox(height: 16),
            const Hairline(),
          ],

          const SizedBox(height: 16),
          const Hairline(),
          const SizedBox(height: 12),

          // Chips de filtro
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _FilterChip(
                  label: 'Todas',
                  selected: _statusFilter == null,
                  onTap: () => setState(() => _statusFilter = null),
                ),
                const SizedBox(width: 6),
                _FilterChip(
                  label: 'Pendientes',
                  selected: _statusFilter == 'pending',
                  onTap: () => setState(() => _statusFilter = 'pending'),
                ),
                const SizedBox(width: 6),
                _FilterChip(
                  label: 'Confirmadas',
                  selected: _statusFilter == 'confirmed',
                  onTap: () => setState(() => _statusFilter = 'confirmed'),
                ),
                const SizedBox(width: 6),
                _FilterChip(
                  label: 'Completadas',
                  selected: _statusFilter == 'completed',
                  onTap: () => setState(() => _statusFilter = 'completed'),
                ),
                const SizedBox(width: 6),
                _FilterChip(
                  label: 'Canceladas',
                  selected: _statusFilter == 'cancelled',
                  onTap: () => setState(() => _statusFilter = 'cancelled'),
                ),
              ],
            ),
          ),

          const SizedBox(height: 12),
          const Hairline(),
          const SizedBox(height: 12),

          // Lista de citas
          if (filteredAppts.isEmpty)
            const EmptyHint('No hay citas que coincidan con el filtro.')
          else
            ...filteredAppts.map((a) => _ApptCard(
              appt: a,
              onStatusChange: (status) => context.read<AppState>().updateAppointmentStatus(a.id, status),
            )),
        ],
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Text(
        text,
        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: OmniColors.secondary),
      );
}

class _ApptCard extends StatelessWidget {
  const _ApptCard({required this.appt, required this.onStatusChange});
  final Appointment appt;
  final Future<String?> Function(String) onStatusChange;

  @override
  Widget build(BuildContext context) {
    final isToday = () {
      try {
        final dt = DateTime.parse(appt.scheduledStart).toLocal();
        final now = DateTime.now();
        return dt.year == now.year && dt.month == now.month && dt.day == now.day;
      } catch (_) { return false; }
    }();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Fecha/hora
              SizedBox(
                width: 58,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      timeHm(appt.scheduledStart),
                      style: GoogleFonts.jetBrainsMono(fontSize: 13, fontWeight: FontWeight.w800),
                    ),
                    Text(
                      dateShort(appt.scheduledStart),
                      style: GoogleFonts.plusJakartaSans(fontSize: 11, color: OmniColors.muted),
                    ),
                    if (isToday) ...[
                      const SizedBox(height: 2),
                      const StatusPill('HOY', kind: 'warning'),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 12),

              // Info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      appt.notes.isNotEmpty ? appt.notes : 'Cita',
                      style: GoogleFonts.plusJakartaSans(fontSize: 14, fontWeight: FontWeight.w700),
                    ),
                    Text(
                      appt.staffName,
                      style: GoogleFonts.plusJakartaSans(fontSize: 12, color: OmniColors.muted),
                    ),
                    if (appt.customerName != null && appt.customerName!.isNotEmpty)
                      Text(
                        appt.customerName!,
                        style: GoogleFonts.plusJakartaSans(fontSize: 12, color: OmniColors.secondary),
                      ),
                  ],
                ),
              ),

              // Estado + menú
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  StatusPill(apptStatusLabel(appt.status), kind: _apptKind(appt.status)),
                  if (appt.status != 'completed' && appt.status != 'cancelled') ...[
                    const SizedBox(height: 4),
                    _StatusMenu(appt: appt, onStatusChange: onStatusChange),
                  ],
                ],
              ),
            ],
          ),
        ),
        const Hairline(),
      ],
    );
  }

  String _apptKind(String s) {
    switch (s) {
      case 'completed': return 'success';
      case 'cancelled': case 'no_show': return 'danger';
      default: return 'neutral';
    }
  }
}

class _StatusMenu extends StatelessWidget {
  const _StatusMenu({required this.appt, required this.onStatusChange});
  final Appointment appt;
  final Future<String?> Function(String) onStatusChange;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      padding: EdgeInsets.zero,
      child: const Icon(Icons.more_horiz, size: 18, color: OmniColors.muted),
      onSelected: (s) async {
        final err = await onStatusChange(s);
        if (err != null && context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err), backgroundColor: OmniColors.rose));
        }
      },
      itemBuilder: (_) => [
        if (appt.status != 'confirmed')
          const PopupMenuItem(value: 'confirmed', child: Text('Confirmar')),
        const PopupMenuItem(value: 'completed', child: Text('Completada')),
        const PopupMenuItem(value: 'no_show', child: Text('No vino')),
        const PopupMenuItem(value: 'cancelled', child: Text('Cancelar')),
      ],
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({required this.label, required this.selected, required this.onTap});
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(2),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? OmniColors.ink : OmniColors.paper,
          border: Border.all(color: selected ? OmniColors.ink : OmniColors.dividerStrong),
          borderRadius: BorderRadius.circular(2),
        ),
        child: Text(
          label,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
            color: selected ? Colors.white : OmniColors.ink,
          ),
        ),
      ),
    );
  }
}
