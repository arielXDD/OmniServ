import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:omniserv_mobile/shared/models/models.dart';
import 'package:omniserv_mobile/modules/owner/app_state.dart';
import 'package:omniserv_mobile/shared/theme/omni_theme.dart';
import 'package:omniserv_mobile/shared/widgets/widgets.dart';

class InventarioScreen extends StatefulWidget {
  const InventarioScreen({super.key});
  @override
  State<InventarioScreen> createState() => _InventarioScreenState();
}

class _InventarioScreenState extends State<InventarioScreen> {
  bool _onlyLow = false;
  String _search = '';
  String? _adjustingItemId;

  bool _showForm = false;
  bool _savingItem = false;
  String _itemType = 'product'; // 'product' | 'service'
  final _nameCtrl = TextEditingController();
  final _priceCtrl = TextEditingController();
  final _skuCtrl = TextEditingController();
  final _initialQtyCtrl = TextEditingController(text: '0');
  final _minStockCtrl = TextEditingController(text: '2');

  @override
  void dispose() {
    _nameCtrl.dispose();
    _priceCtrl.dispose();
    _skuCtrl.dispose();
    _initialQtyCtrl.dispose();
    _minStockCtrl.dispose();
    super.dispose();
  }

  void _clearForm() {
    _nameCtrl.clear();
    _priceCtrl.clear();
    _skuCtrl.clear();
    _initialQtyCtrl.text = '0';
    _minStockCtrl.text = '2';
    _itemType = 'product';
  }

  Future<void> _saveNewItem(AppState state) async {
    final name = _nameCtrl.text.trim();
    final price = double.tryParse(_priceCtrl.text.trim()) ?? 0;
    if (name.isEmpty || price <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ingresa un nombre y precio válidos'), backgroundColor: OmniColors.rose),
      );
      return;
    }

    setState(() => _savingItem = true);
    final initialQty = double.tryParse(_initialQtyCtrl.text.trim()) ?? 0;
    final minStock = double.tryParse(_minStockCtrl.text.trim()) ?? 0;

    final err = await state.createCatalogItem(
      name: name,
      type: _itemType,
      sku: _skuCtrl.text.trim(),
      basePrice: price,
      trackInventory: _itemType == 'product',
      initialQty: initialQty,
      minStock: minStock,
    );

    if (mounted) {
      setState(() => _savingItem = false);
      if (err != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(err), backgroundColor: OmniColors.rose),
        );
      } else {
        _clearForm();
        setState(() => _showForm = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('¡Ítem registrado en catálogo!'), backgroundColor: OmniColors.cash),
        );
      }
    }
  }

  Future<void> _adjust(AppState state, InventoryItem item, double delta) async {
    setState(() => _adjustingItemId = item.id);
    final err = await state.adjustStock(item.id, delta);
    if (mounted) {
      setState(() => _adjustingItemId = null);
      if (err != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(err), backgroundColor: OmniColors.rose),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${item.name}: stock ajustado (${delta > 0 ? "+$delta" : delta})'),
            backgroundColor: OmniColors.cash,
            duration: const Duration(seconds: 1),
          ),
        );
      }
    }
  }

  void _showCustomAdjustModal(BuildContext context, AppState state, InventoryItem item) {
    final deltaCtrl = TextEditingController();
    final noteCtrl = TextEditingController();
    bool isAdding = true;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: Text('Ajustar stock: ${item.name}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Stock actual: ${item.quantity} ${item.unit}',
                style: GoogleFonts.plusJakartaSans(fontSize: 13, color: OmniColors.muted),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        backgroundColor: isAdding ? OmniColors.ink : Colors.transparent,
                        foregroundColor: isAdding ? Colors.white : OmniColors.ink,
                      ),
                      onPressed: () => setModalState(() => isAdding = true),
                      child: const Text('Entrada (+)'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        backgroundColor: !isAdding ? OmniColors.rose : Colors.transparent,
                        foregroundColor: !isAdding ? Colors.white : OmniColors.ink,
                      ),
                      onPressed: () => setModalState(() => isAdding = false),
                      child: const Text('Salida (-)'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: deltaCtrl,
                keyboardType: TextInputType.number,
                autofocus: true,
                decoration: InputDecoration(
                  labelText: 'Cantidad',
                  hintText: 'Ej. 5',
                  suffixText: item.unit,
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: noteCtrl,
                decoration: const InputDecoration(
                  labelText: 'Motivo / Nota (opcional)',
                  hintText: 'Ej. Compra / Merma / Corrección',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () async {
                final qty = double.tryParse(deltaCtrl.text.trim()) ?? 0;
                if (qty <= 0) return;
                Navigator.pop(ctx);
                final signedDelta = isAdding ? qty : -qty;
                final err = await state.adjustStock(item.id, signedDelta, note: noteCtrl.text.trim());
                if (context.mounted) {
                  if (err != null) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(err), backgroundColor: OmniColors.rose),
                    );
                  } else {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('${item.name}: stock ajustado ($signedDelta ${item.unit})'),
                        backgroundColor: OmniColors.cash,
                      ),
                    );
                  }
                }
              },
              child: const Text('Aplicar ajuste'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    var items = state.inventory.where((i) =>
        _search.isEmpty || i.name.toLowerCase().contains(_search.toLowerCase())).toList();
    if (_onlyLow) items = items.where((i) => i.isLow).toList();

    final canAdjust = state.user?.role == 'owner' || state.user?.role == 'admin';

    final totalValuation = state.inventory.fold<double>(
      0.0,
      (sum, item) {
        final catItem = state.catalog.cast<CatalogItem?>().firstWhere(
              (c) => c?.id == item.id || c?.name.toLowerCase() == item.name.toLowerCase(),
              orElse: () => null,
            );
        final price = catItem?.basePrice ?? 0.0;
        return sum + (item.quantity * price);
      },
    );

    return Scaffold(
      backgroundColor: OmniColors.canvas,
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Inventario & Almacén'),
            Text(
              '${state.inventory.length} productos · Valuación: \$${totalValuation.toStringAsFixed(2)}',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 11,
                color: OmniColors.muted,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, thickness: 1, color: OmniColors.dividerStrong),
        ),
        actions: [
          IconButton(
            tooltip: 'Escanear código',
            icon: const Icon(Icons.qr_code_scanner),
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Lector activado: Cámara y pistola Bluetooth listas.'),
                  backgroundColor: OmniColors.ink,
                  duration: Duration(seconds: 2),
                ),
              );
            },
          ),
          if (canAdjust)
            IconButton(
              tooltip: 'Nuevo ítem / producto',
              icon: Icon(_showForm ? Icons.close : Icons.add),
              onPressed: () {
                setState(() {
                  _showForm = !_showForm;
                  if (!_showForm) _clearForm();
                });
              },
            ),
          IconButton(
            tooltip: 'Solo críticos',
            icon: Icon(
              _onlyLow ? Icons.filter_alt : Icons.filter_alt_outlined,
              color: _onlyLow ? OmniColors.rose : null,
            ),
            onPressed: () => setState(() => _onlyLow = !_onlyLow),
          ),
        ],
      ),
      body: Column(
        children: [
          if (_showForm) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'ALTA DE PRODUCTO / SERVICIO',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.8,
                      color: OmniColors.ink,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            backgroundColor: _itemType == 'product' ? OmniColors.ink : Colors.transparent,
                            foregroundColor: _itemType == 'product' ? Colors.white : OmniColors.ink,
                          ),
                          onPressed: () => setState(() => _itemType = 'product'),
                          child: const Text('Producto'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            backgroundColor: _itemType == 'service' ? OmniColors.ink : Colors.transparent,
                            foregroundColor: _itemType == 'service' ? Colors.white : OmniColors.ink,
                          ),
                          onPressed: () => setState(() => _itemType = 'service'),
                          child: const Text('Servicio'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _nameCtrl,
                    decoration: const InputDecoration(labelText: 'Nombre del ítem *', hintText: 'Ej. Pomada Mate / Corte'),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _priceCtrl,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          decoration: const InputDecoration(labelText: 'Precio base (\$)', hintText: '150.00'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: _skuCtrl,
                          decoration: const InputDecoration(labelText: 'SKU / Código', hintText: 'OPC-123'),
                        ),
                      ),
                    ],
                  ),
                  if (_itemType == 'product') ...[
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _initialQtyCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(labelText: 'Stock inicial', hintText: '10'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: _minStockCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(labelText: 'Stock mínimo', hintText: '3'),
                          ),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 10),
                  FilledButton(
                    onPressed: _savingItem ? null : () => _saveNewItem(state),
                    child: _savingItem
                        ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                        : const Text('Guardar en Catálogo'),
                  ),
                  const SizedBox(height: 12),
                  const Hairline(),
                ],
              ),
            ),
          ],
          // Búsqueda
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: TextField(
              onChanged: (v) => setState(() => _search = v),
              decoration: const InputDecoration(
                hintText: 'Buscar por producto o SKU',
                prefixIcon: Icon(Icons.search, size: 18),
              ),
            ),
          ),

          // Lista con pull-to-refresh
          Expanded(
            child: RefreshIndicator(
              color: OmniColors.ink,
              onRefresh: () => state.loadAll(),
              child: items.isEmpty
                  ? const Center(child: EmptyHint('Sin ítems en inventario.'))
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
                      itemCount: items.length,
                      separatorBuilder: (_, _) => const Hairline(),
                      itemBuilder: (_, i) {
                        final item = items[i];
                        final isBusy = _adjustingItemId == item.id;

                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(item.name, style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700, fontSize: 14)),
                                    const SizedBox(height: 2),
                                    Row(
                                      children: [
                                        Text('Min. ${item.minStock} ${item.unit}', style: GoogleFonts.plusJakartaSans(fontSize: 12, color: OmniColors.muted)),
                                        const SizedBox(width: 8),
                                        if (item.isLow)
                                          const StatusPill('CRÍTICO', kind: 'danger')
                                        else
                                          const StatusPill('OK', kind: 'success'),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    '${item.quantity} ${item.unit}',
                                    style: GoogleFonts.jetBrainsMono(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 16,
                                      color: item.isLow ? OmniColors.rose : OmniColors.ink,
                                    ),
                                  ),
                                  if (canAdjust) ...[
                                    const SizedBox(height: 4),
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        _AdjustBtn(
                                          label: '-1',
                                          isBusy: isBusy,
                                          onTap: () => _adjust(state, item, -1),
                                        ),
                                        const SizedBox(width: 4),
                                        _AdjustBtn(
                                          label: '+1',
                                          isBusy: isBusy,
                                          onTap: () => _adjust(state, item, 1),
                                        ),
                                        const SizedBox(width: 4),
                                        _AdjustBtn(
                                          label: '...',
                                          isBusy: isBusy,
                                          onTap: () => _showCustomAdjustModal(context, state, item),
                                        ),
                                      ],
                                    ),
                                  ],
                                ],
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

class _AdjustBtn extends StatelessWidget {
  const _AdjustBtn({
    required this.label,
    required this.isBusy,
    required this.onTap,
  });

  final String label;
  final bool isBusy;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: isBusy ? null : onTap,
      borderRadius: BorderRadius.circular(2),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: OmniColors.paper,
          border: Border.all(color: OmniColors.dividerStrong),
          borderRadius: BorderRadius.circular(2),
        ),
        child: Text(
          label,
          style: GoogleFonts.jetBrainsMono(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: isBusy ? OmniColors.muted : OmniColors.ink,
          ),
        ),
      ),
    );
  }
}
