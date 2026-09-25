import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:omniserv_mobile/shared/models/models.dart';
import 'package:omniserv_mobile/core/net/api_client.dart';
import 'package:omniserv_mobile/modules/owner/app_state.dart';
import 'package:omniserv_mobile/shared/theme/omni_theme.dart';
import 'package:omniserv_mobile/shared/utils/format.dart';
import 'package:omniserv_mobile/shared/widgets/widgets.dart';

class ClientesScreen extends StatefulWidget {
  const ClientesScreen({super.key});
  @override
  State<ClientesScreen> createState() => _ClientesScreenState();
}

class _ClientesScreenState extends State<ClientesScreen> {
  String _search = '';
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  bool _saving = false;
  bool _showForm = false;
  Customer? _editingCustomer;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _emailCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  void _startCreate() {
    setState(() {
      _editingCustomer = null;
      _nameCtrl.clear();
      _phoneCtrl.clear();
      _emailCtrl.clear();
      _notesCtrl.clear();
      _showForm = true;
    });
  }

  void _startEdit(Customer c) {
    setState(() {
      _editingCustomer = c;
      _nameCtrl.text = c.fullName;
      _phoneCtrl.text = c.phone ?? '';
      _emailCtrl.text = c.email ?? '';
      _notesCtrl.text = c.notes ?? '';
      _showForm = true;
    });
  }

  void _cancelForm() {
    setState(() {
      _showForm = false;
      _editingCustomer = null;
      _nameCtrl.clear();
      _phoneCtrl.clear();
      _emailCtrl.clear();
      _notesCtrl.clear();
    });
  }

  Future<void> _save(AppState state) async {
    if (_nameCtrl.text.trim().isEmpty) return;
    setState(() => _saving = true);
    try {
      if (_editingCustomer == null) {
        await api.post('/customers', {
          'full_name': _nameCtrl.text.trim(),
          if (_phoneCtrl.text.isNotEmpty) 'phone': _phoneCtrl.text.trim(),
          if (_emailCtrl.text.isNotEmpty) 'email': _emailCtrl.text.trim(),
          if (_notesCtrl.text.isNotEmpty) 'notes': _notesCtrl.text.trim(),
        });
      } else {
        final err = await state.updateCustomer(
          _editingCustomer!.id,
          fullName: _nameCtrl.text.trim(),
          phone: _phoneCtrl.text.trim(),
          email: _emailCtrl.text.trim(),
          notes: _notesCtrl.text.trim(),
        );
        if (err != null) throw Exception(err);
      }
      await state.loadAll();
      _cancelForm();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_editingCustomer == null ? 'Cliente guardado' : 'Cliente actualizado'),
            backgroundColor: OmniColors.cash,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString()), backgroundColor: OmniColors.rose),
        );
      }
    }
    if (mounted) setState(() => _saving = false);
  }

  void _showHistoryModal(BuildContext context, Customer customer) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(8))),
      builder: (ctx) => _CustomerHistorySheet(customer: customer),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final customers = state.customers.where((c) =>
        _search.isEmpty ||
        c.fullName.toLowerCase().contains(_search.toLowerCase()) ||
        (c.phone ?? '').contains(_search) ||
        (c.email ?? '').toLowerCase().contains(_search.toLowerCase())).toList();

    return Scaffold(
      backgroundColor: OmniColors.canvas,
      appBar: AppBar(
        title: const Text('Clientes'),
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, thickness: 1, color: OmniColors.dividerStrong),
        ),
        actions: [
          IconButton(
            icon: Icon(_showForm ? Icons.close : Icons.person_add_outlined),
            onPressed: () {
              if (_showForm) {
                _cancelForm();
              } else {
                _startCreate();
              }
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // Búsqueda
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: TextField(
              onChanged: (v) => setState(() => _search = v),
              decoration: const InputDecoration(
                hintText: 'Buscar por nombre, teléfono o correo',
                prefixIcon: Icon(Icons.search, size: 18),
              ),
            ),
          ),

          // Formulario (Crear o Editar)
          if (_showForm)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Hairline(),
                  const SizedBox(height: 12),
                  Text(
                    _editingCustomer == null ? 'NUEVA FICHA DE CLIENTE' : 'EDITAR FICHA DE CLIENTE',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.8,
                      color: OmniColors.ink,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(controller: _nameCtrl, decoration: const InputDecoration(labelText: 'Nombre completo *')),
                  const SizedBox(height: 8),
                  TextField(controller: _phoneCtrl, decoration: const InputDecoration(labelText: 'Teléfono'), keyboardType: TextInputType.phone),
                  const SizedBox(height: 8),
                  TextField(controller: _emailCtrl, decoration: const InputDecoration(labelText: 'Correo'), keyboardType: TextInputType.emailAddress),
                  const SizedBox(height: 8),
                  TextField(controller: _notesCtrl, decoration: const InputDecoration(labelText: 'Notas / Preferencias'), maxLines: 2),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton(
                          onPressed: _saving ? null : () => _save(state),
                          child: _saving
                              ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                              : Text(_editingCustomer == null ? 'Guardar cliente' : 'Actualizar cliente'),
                        ),
                      ),
                      if (_editingCustomer != null) ...[
                        const SizedBox(width: 8),
                        OutlinedButton(
                          onPressed: _saving ? null : _cancelForm,
                          child: const Text('Cancelar'),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 12),
                  const Hairline(),
                ],
              ),
            ),

          // Lista
          Expanded(
            child: RefreshIndicator(
              color: OmniColors.ink,
              onRefresh: () => state.loadAll(),
              child: customers.isEmpty
                  ? const Center(child: EmptyHint('Sin clientes registrados.'))
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
                      itemCount: customers.length,
                      separatorBuilder: (_, _) => const Hairline(),
                      itemBuilder: (_, i) {
                        final c = customers[i];
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          child: Row(
                            children: [
                              Container(
                                width: 38,
                                height: 38,
                                decoration: BoxDecoration(
                                  color: OmniColors.paper,
                                  border: Border.all(color: OmniColors.dividerStrong),
                                  borderRadius: BorderRadius.circular(2),
                                ),
                                child: Center(
                                  child: Text(
                                    c.fullName.isNotEmpty ? c.fullName[0].toUpperCase() : '?',
                                    style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w800, fontSize: 16),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(c.fullName, style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700, fontSize: 14)),
                                    if (c.phone != null && c.phone!.isNotEmpty)
                                      Text(c.phone!, style: GoogleFonts.plusJakartaSans(fontSize: 12, color: OmniColors.muted)),
                                    if (c.email != null && c.email!.isNotEmpty)
                                      Text(c.email!, style: GoogleFonts.plusJakartaSans(fontSize: 12, color: OmniColors.muted)),
                                    if (c.notes != null && c.notes!.isNotEmpty)
                                      Text(c.notes!, style: GoogleFonts.plusJakartaSans(fontSize: 11, color: OmniColors.muted, fontStyle: FontStyle.italic), maxLines: 1, overflow: TextOverflow.ellipsis),
                                  ],
                                ),
                              ),
                              IconButton(
                                icon: const Icon(Icons.history, size: 20, color: OmniColors.ink),
                                tooltip: 'Historial',
                                onPressed: () => _showHistoryModal(context, c),
                              ),
                              IconButton(
                                icon: const Icon(Icons.edit_outlined, size: 20, color: OmniColors.ink),
                                tooltip: 'Editar',
                                onPressed: () => _startEdit(c),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CustomerHistorySheet extends StatefulWidget {
  const _CustomerHistorySheet({required this.customer});
  final Customer customer;

  @override
  State<_CustomerHistorySheet> createState() => _CustomerHistorySheetState();
}

class _CustomerHistorySheetState extends State<_CustomerHistorySheet> {
  CustomerHistory? _history;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final state = context.read<AppState>();
    final h = await state.getCustomerHistory(widget.customer.id);
    if (mounted) {
      setState(() {
        _history = h;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final mono = Theme.of(context).extension<OmniTokens>()!.mono;

    return DraggableScrollableSheet(
      initialChildSize: 0.7,
      maxChildSize: 0.9,
      minChildSize: 0.4,
      expand: false,
      builder: (_, scrollController) => Container(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(width: 36, height: 4, decoration: BoxDecoration(color: OmniColors.dividerStrong, borderRadius: BorderRadius.circular(2))),
            ),
            const SizedBox(height: 16),
            Text(widget.customer.fullName, style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w800, fontSize: 18)),
            Text('Historial de compras y citas', style: GoogleFonts.plusJakartaSans(fontSize: 12, color: OmniColors.muted)),
            const SizedBox(height: 12),
            const Hairline(),
            const SizedBox(height: 12),
            if (_loading)
              const Expanded(child: Center(child: CircularProgressIndicator(color: OmniColors.ink)))
            else if (_history == null)
              const Expanded(child: Center(child: Text('No se pudo cargar el historial.')))
            else
              Expanded(
                child: ListView(
                  controller: scrollController,
                  children: [
                    const Kicker('Ventas ligadas'),
                    const SizedBox(height: 8),
                    if (_history!.sales.isEmpty)
                      const EmptyHint('Sin ventas ligadas.')
                    else
                      ..._history!.sales.map((s) => Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: Row(
                              children: [
                                Text('#${s.ticketNumber}', style: mono.copyWith(fontSize: 11, color: OmniColors.muted)),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(s.itemSummary.isNotEmpty ? s.itemSummary : 'Venta', style: GoogleFonts.plusJakartaSans(fontSize: 13, fontWeight: FontWeight.w600)),
                                ),
                                StatusPill(s.status),
                                const SizedBox(width: 8),
                                Text(money(s.total), style: mono.copyWith(fontSize: 13, fontWeight: FontWeight.w800)),
                              ],
                            ),
                          )),
                    const SizedBox(height: 16),
                    const Hairline(),
                    const SizedBox(height: 12),
                    const Kicker('Citas programadas'),
                    const SizedBox(height: 8),
                    if (_history!.appointments.isEmpty)
                      const EmptyHint('Sin citas ligadas.')
                    else
                      ..._history!.appointments.map((a) => Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(timeHm(a.scheduledStart), style: mono.copyWith(fontSize: 13, fontWeight: FontWeight.w700)),
                                      if (a.notes.isNotEmpty)
                                        Text(a.notes, style: GoogleFonts.plusJakartaSans(fontSize: 12, color: OmniColors.muted)),
                                    ],
                                  ),
                                ),
                                StatusPill(a.status),
                              ],
                            ),
                          )),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
