import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:omniserv_mobile/shared/models/models.dart';
import 'package:omniserv_mobile/modules/owner/app_state.dart';
import 'package:omniserv_mobile/shared/theme/omni_theme.dart';
import 'package:omniserv_mobile/shared/widgets/widgets.dart';

class ProveedoresScreen extends StatefulWidget {
  const ProveedoresScreen({super.key});

  @override
  State<ProveedoresScreen> createState() => _ProveedoresScreenState();
}

class _ProveedoresScreenState extends State<ProveedoresScreen> {
  String _search = '';
  final _nameCtrl = TextEditingController();
  final _contactCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  bool _saving = false;
  bool _showForm = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _contactCtrl.dispose();
    _phoneCtrl.dispose();
    _emailCtrl.dispose();
    super.dispose();
  }

  void _startCreate() {
    setState(() {
      _nameCtrl.clear();
      _contactCtrl.clear();
      _phoneCtrl.clear();
      _emailCtrl.clear();
      _showForm = true;
    });
  }

  void _cancelForm() {
    setState(() {
      _showForm = false;
      _nameCtrl.clear();
      _contactCtrl.clear();
      _phoneCtrl.clear();
      _emailCtrl.clear();
    });
  }

  Future<void> _save(AppState state) async {
    if (_nameCtrl.text.trim().isEmpty) return;
    setState(() => _saving = true);
    final err = await state.createSupplier(
      name: _nameCtrl.text.trim(),
      contactName: _contactCtrl.text.trim(),
      phone: _phoneCtrl.text.trim(),
      email: _emailCtrl.text.trim(),
    );
    if (!mounted) return;
    setState(() => _saving = false);
    if (err != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(err), backgroundColor: OmniColors.rose),
      );
    } else {
      _cancelForm();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Proveedor registrado'), backgroundColor: OmniColors.cash),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final suppliers = state.suppliers.where((s) {
      if (_search.isEmpty) return true;
      final q = _search.toLowerCase();
      return s.name.toLowerCase().contains(q) ||
          s.contactName.toLowerCase().contains(q) ||
          s.phone.toLowerCase().contains(q);
    }).toList();

    return Scaffold(
      backgroundColor: OmniColors.canvas,
      appBar: AppBar(
        title: const Text('Proveedores'),
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, thickness: 1, color: OmniColors.dividerStrong),
        ),
        actions: [
          if (!_showForm)
            TextButton.icon(
              icon: const Icon(Icons.add, size: 18, color: OmniColors.ink),
              label: Text('Nuevo', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700, color: OmniColors.ink)),
              onPressed: _startCreate,
            ),
        ],
      ),
      body: _showForm
          ? _buildForm(state)
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                  child: TextField(
                    onChanged: (v) => setState(() => _search = v),
                    decoration: const InputDecoration(
                      hintText: 'Buscar proveedor o contacto',
                      prefixIcon: Icon(Icons.search, size: 18),
                      contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    ),
                  ),
                ),
                Expanded(
                  child: RefreshIndicator(
                    color: OmniColors.ink,
                    onRefresh: () => state.loadAll(),
                    child: suppliers.isEmpty
                        ? const Center(child: EmptyHint('Sin proveedores registrados.'))
                        : ListView.separated(
                            padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
                            itemCount: suppliers.length,
                            separatorBuilder: (_, _) => const Hairline(),
                            itemBuilder: (_, i) => _SupplierRow(supplier: suppliers[i]),
                          ),
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildForm(AppState state) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text(
          'Nuevo Proveedor',
          style: GoogleFonts.plusJakartaSans(fontSize: 18, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _nameCtrl,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Nombre de la empresa o proveedor *',
            hintText: 'Ej. Distribuidora Central',
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _contactCtrl,
          decoration: const InputDecoration(
            labelText: 'Persona de contacto',
            hintText: 'Ej. Juan Pérez',
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _phoneCtrl,
          keyboardType: TextInputType.phone,
          decoration: const InputDecoration(
            labelText: 'Teléfono',
            hintText: 'Ej. 55 1234 5678',
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _emailCtrl,
          keyboardType: TextInputType.emailAddress,
          decoration: const InputDecoration(
            labelText: 'Correo electrónico',
            hintText: 'Ej. ventas@proveedor.com',
          ),
        ),
        const SizedBox(height: 24),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: _saving ? null : _cancelForm,
                child: const Text('Cancelar'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: FilledButton(
                onPressed: _saving ? null : () => _save(state),
                child: _saving
                    ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Text('Guardar'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _SupplierRow extends StatelessWidget {
  const _SupplierRow({required this.supplier});
  final Supplier supplier;

  @override
  Widget build(BuildContext context) {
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
            child: const Icon(Icons.store_outlined, size: 20, color: OmniColors.ink),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  supplier.name,
                  style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700, fontSize: 14),
                ),
                if (supplier.contactName.isNotEmpty)
                  Text(
                    'Contacto: ${supplier.contactName}',
                    style: GoogleFonts.plusJakartaSans(fontSize: 12, color: OmniColors.muted),
                  ),
                if (supplier.phone.isNotEmpty || supplier.email.isNotEmpty)
                  Text(
                    [supplier.phone, supplier.email].where((s) => s.isNotEmpty).join(' · '),
                    style: GoogleFonts.plusJakartaSans(fontSize: 11, color: OmniColors.secondary),
                  ),
              ],
            ),
          ),
          StatusPill(supplier.status.toUpperCase()),
        ],
      ),
    );
  }
}
