import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import 'package:omniserv_mobile/core/db/local_db.dart';
import 'package:omniserv_mobile/modules/activation/qr_scan_screen.dart';
import 'package:omniserv_mobile/shared/theme/omni_theme.dart';

enum CatalogMode { inventory, pos }

/// Catálogo del teléfono activado, leído de la base local cifrada: funciona sin red.
///
/// - Inventario: existencias y aviso de stock bajo (`min_stock`), con filtro.
/// - Punto de venta: precios con impuesto. El carrito y el cobro llegan en M4.
///
/// Búsqueda por nombre, SKU o código de barras, y escaneo con la cámara (M3.1).
class DeviceCatalogScreen extends StatefulWidget {
  const DeviceCatalogScreen({super.key, required this.db, required this.mode});

  final LocalDb db;
  final CatalogMode mode;

  @override
  State<DeviceCatalogScreen> createState() => _DeviceCatalogScreenState();
}

class _DeviceCatalogScreenState extends State<DeviceCatalogScreen> {
  final _search = TextEditingController();
  List<CatalogItem>? _items;
  bool _onlyLow = false;

  bool get _inventory => widget.mode == CatalogMode.inventory;

  static bool isLow(CatalogItem i) => i.stock != null && i.stock! <= (i.minStock ?? 0);

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final list = await widget.db.searchCatalog(_search.text, limit: 500);
    if (!mounted) return;
    setState(() => _items = list);
  }

  Future<void> _scan() async {
    final raw = await Navigator.of(context).push<String>(MaterialPageRoute(
      builder: (_) => QrScanScreen(
        title: 'Escanear producto',
        formats: const [
          BarcodeFormat.ean13,
          BarcodeFormat.ean8,
          BarcodeFormat.upcA,
          BarcodeFormat.upcE,
          BarcodeFormat.code128,
          BarcodeFormat.code39,
          BarcodeFormat.qrCode,
        ],
        accept: (raw) => raw.trim().isNotEmpty,
      ),
    ));
    if (raw == null) return;
    _search.text = raw.trim();
    await _load();
    if (mounted && (_items?.isEmpty ?? true)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Ningún producto con el código ${raw.trim()}.')),
      );
    }
  }

  String _money(double v) => '\$${v.toStringAsFixed(2)}';

  String _qty(double v) => v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(2);

  Widget _tile(CatalogItem i) {
    final low = isLow(i);
    final subtitle = [
      if (i.sku.isNotEmpty) 'SKU ${i.sku}',
      if (i.barcode.isNotEmpty) i.barcode,
      if (!_inventory && i.taxRatePct > 0) 'IVA ${i.taxRatePct.toStringAsFixed(0)}%',
    ].join(' · ');
    return Card(
      key: Key('item_${i.id}'),
      child: ListTile(
        leading: Icon(i.type == 'service' ? Icons.content_cut : Icons.inventory_2_outlined),
        title: Text(i.name),
        subtitle: subtitle.isEmpty ? null : Text(subtitle),
        trailing: _inventory
            ? Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    i.stock == null ? '—' : '${_qty(i.stock!)} ${i.unit}'.trim(),
                    style: TextStyle(fontWeight: FontWeight.w700, color: low ? OmniColors.rose : null),
                  ),
                  if (low) const Text('Stock bajo', style: TextStyle(color: OmniColors.rose, fontSize: 12)),
                ],
              )
            : Text(_money(i.basePrice), style: const TextStyle(fontWeight: FontWeight.w700)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final all = _items;
    final shown = all == null ? null : (_onlyLow ? all.where(isLow).toList() : all);
    final lowCount = all?.where(isLow).length ?? 0;
    return Scaffold(
      backgroundColor: OmniColors.canvas,
      appBar: AppBar(title: Text(_inventory ? 'Inventario' : 'Punto de venta')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: TextField(
              key: const Key('catalog_search'),
              controller: _search,
              onChanged: (_) => _load(),
              decoration: InputDecoration(
                hintText: 'Buscar por nombre, SKU o código',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: IconButton(
                  tooltip: 'Escanear código de barras',
                  icon: const Icon(Icons.qr_code_scanner),
                  onPressed: _scan,
                ),
              ),
            ),
          ),
          if (_inventory)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  FilterChip(
                    key: const Key('only_low'),
                    label: Text('Solo stock bajo ($lowCount)'),
                    selected: _onlyLow,
                    onSelected: (v) => setState(() => _onlyLow = v),
                  ),
                ],
              ),
            ),
          if (!_inventory)
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Text(
                'Consulta de precios sin conexión. El cobro desde el teléfono llega en la siguiente fase.',
                style: TextStyle(color: OmniColors.secondary, fontSize: 13),
              ),
            ),
          Expanded(
            child: shown == null
                ? const Center(child: CircularProgressIndicator())
                : shown.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Text(
                            _search.text.isEmpty && !_onlyLow
                                ? 'No hay productos descargados. Sincroniza desde el inicio.'
                                : 'Sin resultados.',
                            key: const Key('catalog_empty'),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      )
                    : RefreshIndicator(
                        onRefresh: _load,
                        child: ListView(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                          children: [for (final i in shown) _tile(i)],
                        ),
                      ),
          ),
        ],
      ),
    );
  }
}
