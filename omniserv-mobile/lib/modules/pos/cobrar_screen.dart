import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:omniserv_mobile/shared/models/models.dart';
import 'package:omniserv_mobile/modules/owner/app_state.dart';
import 'package:omniserv_mobile/shared/theme/omni_theme.dart';
import 'package:omniserv_mobile/shared/utils/format.dart';
import 'package:omniserv_mobile/shared/widgets/widgets.dart';
import 'package:omniserv_mobile/modules/pos/ticket_modal.dart';
import 'package:omniserv_mobile/modules/payments/transfer_qr.dart';

class CobrarScreen extends StatefulWidget {
  const CobrarScreen({super.key});

  @override
  State<CobrarScreen> createState() => _CobrarScreenState();
}

class _CobrarScreenState extends State<CobrarScreen> {
  String _search = '';
  String _selectedCustomerId = '';
  bool _paying = false;

  Future<void> _pay(String method) async {
    if (_paying) return;
    if (method == 'transfer') {
      final total = money(context.read<AppState>().cartTotal);
      if (!await showTransferQrSheet(context, total: total) || !mounted) return;
    }
    setState(() => _paying = true);
    final state = context.read<AppState>();
    final res = await state.pay(method, customerId: _selectedCustomerId);
    if (!mounted) return;
    setState(() => _paying = false);

    if (res.error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(res.error!), backgroundColor: OmniColors.rose),
      );
    } else {
      if (res.isOffline) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('¡Venta guardada en cola offline! Se sincronizará al volver la red.'),
            backgroundColor: OmniColors.cash,
            duration: Duration(seconds: 3),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('¡Venta registrada con éxito!'), backgroundColor: OmniColors.cash),
        );
      }

      if (res.ticket != null) {
        showTicketModal(context, res.ticket!);
      }
    }
  }

  Future<void> _openShift() async {
    final ctrl = TextEditingController(text: '500.00');
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
        title: Text('Abrir turno', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w800)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Fondo inicial', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: OmniColors.secondary)),
            const SizedBox(height: 8),
            TextField(
              controller: ctrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              autofocus: true,
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Abrir')),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final amount = double.tryParse(ctrl.text) ?? 0;
    final err = await context.read<AppState>().openShift(amount);
    if (!mounted) return;
    if (err != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(err), backgroundColor: OmniColors.rose),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final mono = Theme.of(context).extension<OmniTokens>()!.mono;
    final hasShift = state.shift != null;
    final items = state.catalog
        .where((i) =>
            _search.isEmpty || i.name.toLowerCase().contains(_search.toLowerCase()))
        .toList();

    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          if (state.pendingOfflineCount > 0)
            Container(
              color: OmniColors.roseBg,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  const Icon(Icons.cloud_off, size: 16, color: OmniColors.rose),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${state.pendingOfflineCount} venta(s) pendiente(s) de sincronizar',
                      style: GoogleFonts.plusJakartaSans(fontSize: 12, fontWeight: FontWeight.w700, color: OmniColors.rose),
                    ),
                  ),
                  TextButton(
                    onPressed: () async {
                      final n = await state.syncOfflineSales();
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(n > 0 ? 'Se sincronizaron $n ventas' : 'Sin conexión con el servidor todavía'),
                            backgroundColor: n > 0 ? OmniColors.cash : OmniColors.rose,
                          ),
                        );
                      }
                    },
                    child: const Text('Sincronizar'),
                  ),
                ],
              ),
            ),

          // ─── Catálogo ────────────────────────────────────────────────
          Expanded(
            child: ColoredBox(
              color: OmniColors.paper,
              child: Column(
                children: [
                  // Toolbar de búsqueda
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
                    child: Row(
                      children: [
                        Expanded(
                          child: TextField(
                            onChanged: (v) => setState(() => _search = v),
                            decoration: const InputDecoration(
                              hintText: 'Buscar servicio o producto',
                              prefixIcon: Icon(Icons.search, size: 18),
                              contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                            ),
                          ),
                        ),
                        if (hasShift) ...[
                          const SizedBox(width: 8),
                          OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                            ),
                            onPressed: () => _closeShiftDialog(context, state, mono),
                            child: const Text('Cerrar turno'),
                          ),
                        ],
                      ],
                    ),
                  ),

                // Lock overlay si no hay turno
                if (!hasShift)
                  Expanded(child: _LockOverlay(onOpenShift: _openShift))
                else if (items.isEmpty)
                  Expanded(child: const Center(child: EmptyHint('Nada en catálogo.')))
                else
                  Expanded(
                    child: GridView.builder(
                      padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        mainAxisSpacing: 10,
                        crossAxisSpacing: 10,
                        childAspectRatio: 1.15,
                      ),
                      itemCount: items.length,
                      itemBuilder: (_, i) => _CatalogTile(
                        item: items[i],
                        mono: mono,
                        onTap: () => context.read<AppState>().cartAdd(items[i]),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),

        // ─── Ticket ──────────────────────────────────────────────────
        _TicketPanel(
          state: state,
          mono: mono,
          selectedCustomerId: _selectedCustomerId,
          onCustomerChange: (v) => setState(() => _selectedCustomerId = v ?? ''),
          onPay: _pay,
          paying: _paying,
        ),
      ],
    ),
  );
}

  Future<void> _closeShiftDialog(BuildContext context, AppState state, TextStyle mono) async {
    final messenger = ScaffoldMessenger.of(context);
    final ctrl = TextEditingController(
        text: state.shift?.expectedAmount.toStringAsFixed(2) ?? '0.00');
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
        title: Text('Cerrar turno', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w800)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Esperado', style: GoogleFonts.plusJakartaSans(fontSize: 12, color: OmniColors.muted)),
                Text(money(state.shift?.expectedAmount ?? 0), style: mono.copyWith(fontWeight: FontWeight.w800)),
              ],
            ),
            const SizedBox(height: 14),
            const Text('Efectivo en caja', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: OmniColors.secondary)),
            const SizedBox(height: 8),
            TextField(controller: ctrl, keyboardType: const TextInputType.numberWithOptions(decimal: true), autofocus: true),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: OmniColors.rose),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Cerrar turno'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    final amount = double.tryParse(ctrl.text) ?? 0;
    final err = await state.closeShift(amount);
    if (err != null) {
      messenger.showSnackBar(
        SnackBar(content: Text(err), backgroundColor: OmniColors.rose),
      );
    }
  }
}

// ─── Subwidgets ───────────────────────────────────────────────────────────────

class _LockOverlay extends StatelessWidget {
  const _LockOverlay({required this.onOpenShift});
  final VoidCallback onOpenShift;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        margin: const EdgeInsets.all(24),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: OmniColors.ink, width: 2),
          borderRadius: BorderRadius.circular(4),
          boxShadow: const [
            BoxShadow(color: OmniColors.ink, offset: Offset(4, 4)),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: OmniColors.canvas,
                shape: BoxShape.circle,
                border: Border.all(color: OmniColors.ink, width: 1.5),
              ),
              child: const Icon(Icons.point_of_sale, size: 24, color: OmniColors.ink),
            ),
            const SizedBox(height: 16),
            const Kicker('Caja Cerrada'),
            const SizedBox(height: 8),
            Text(
              'Abre el turno para cobrar',
              textAlign: TextAlign.center,
              style: GoogleFonts.plusJakartaSans(fontSize: 20, fontWeight: FontWeight.w800, height: 1.2),
            ),
            const SizedBox(height: 8),
            Text(
              'Sin turno activo no es posible registrar ventas. El fondo inicial quedará auditado.',
              textAlign: TextAlign.center,
              style: GoogleFonts.plusJakartaSans(fontSize: 13, color: OmniColors.secondary, height: 1.4),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: FilledButton(
                onPressed: onOpenShift,
                child: const Text('Abrir turno', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}


class _CatalogTile extends StatelessWidget {
  const _CatalogTile({required this.item, required this.mono, required this.onTap});
  final CatalogItem item;
  final TextStyle mono;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(2),
        side: const BorderSide(color: OmniColors.ink, width: 2),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(2),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item.type == 'service' ? 'SERVICIO' : 'PRODUCTO',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.2,
                  color: OmniColors.muted,
                ),
              ),
              const Spacer(),
              Text(
                item.name,
                style: GoogleFonts.plusJakartaSans(fontSize: 15, fontWeight: FontWeight.w800, height: 1.2),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 8),
              Text(money(item.basePrice), style: mono.copyWith(fontSize: 16, fontWeight: FontWeight.w800)),
            ],
          ),
        ),
      ),
    );
  }
}

class _TicketPanel extends StatelessWidget {
  const _TicketPanel({
    required this.state,
    required this.mono,
    required this.selectedCustomerId,
    required this.onCustomerChange,
    required this.onPay,
    required this.paying,
  });
  final AppState state;
  final TextStyle mono;
  final String selectedCustomerId;
  final ValueChanged<String?> onCustomerChange;
  final Future<void> Function(String) onPay;
  final bool paying;

  @override
  Widget build(BuildContext context) {
    final cart = state.cart;
    final total = state.cartTotal;
    final hasShift = state.shift != null;

    return DecoratedBox(
      decoration: const BoxDecoration(
        color: OmniColors.ticket,
        border: Border(top: BorderSide(color: OmniColors.ink, width: 2)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header del ticket
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('TICKET', style: mono.copyWith(fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 1.6)),
                Text('${cart.length} línea${cart.length == 1 ? '' : 's'}', style: mono.copyWith(fontSize: 11, fontWeight: FontWeight.w800)),
              ],
            ),
            const SizedBox(height: 6),
            const Hairline(),

            // Líneas del carrito
            if (cart.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text('Toca un ítem para agregarlo.', style: GoogleFonts.plusJakartaSans(fontSize: 13, color: OmniColors.muted)),
              )
            else
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 200),
                child: SingleChildScrollView(
                  child: Column(
                    children: cart.map((l) => _CartLine(
                      line: l,
                      mono: mono,
                      onQty: (d) => context.read<AppState>().cartQty(l.item.id, d),
                      onRemove: () => context.read<AppState>().cartRemove(l.item.id),
                      onDiscount: (pct) => context.read<AppState>().cartDiscount(l.item.id, pct),
                    )).toList(),
                  ),
                ),
              ),

            const Hairline(),
            const SizedBox(height: 8),

            // Cliente
            if (state.customers.isNotEmpty) ...[
              DropdownButtonFormField<String>(
                initialValue: selectedCustomerId.isEmpty ? null : selectedCustomerId,
                decoration: const InputDecoration(labelText: 'Cliente', isDense: true),
                items: [
                  const DropdownMenuItem(value: '', child: Text('Mostrador')),
                  ...state.customers.map((c) => DropdownMenuItem(value: c.id, child: Text(c.fullName, overflow: TextOverflow.ellipsis))),
                ],
                onChanged: onCustomerChange,
              ),
              const SizedBox(height: 8),
            ],

            // Total
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text('A COBRAR', style: mono.copyWith(fontSize: 11, letterSpacing: 1)),
                Text(money(total), style: mono.copyWith(fontSize: 28, fontWeight: FontWeight.w800, letterSpacing: -1)),
              ],
            ),
            const SizedBox(height: 10),

            // Botones de pago
            Row(
              children: [
                Expanded(
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: OmniColors.cash,
                      minimumSize: const Size(0, 52),
                    ),
                    onPressed: (hasShift && cart.isNotEmpty && !paying) ? () => onPay('cash') : null,
                    child: const Text('Efectivo'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: FilledButton(
                    style: FilledButton.styleFrom(minimumSize: const Size(0, 52)),
                    onPressed: (hasShift && cart.isNotEmpty && !paying) ? () => onPay('card') : null,
                    child: const Text('Tarjeta'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: OmniColors.xfer,
                      minimumSize: const Size(0, 52),
                    ),
                    onPressed: (hasShift && cart.isNotEmpty && !paying) ? () => onPay('transfer') : null,
                    child: const Text('Transferencia', maxLines: 1, overflow: TextOverflow.ellipsis),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _CartLine extends StatelessWidget {
  const _CartLine({
    required this.line,
    required this.mono,
    required this.onQty,
    required this.onRemove,
    required this.onDiscount,
  });
  final CartLine line;
  final TextStyle mono;
  final void Function(int) onQty;
  final VoidCallback onRemove;
  final void Function(double) onDiscount;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(line.item.name, style: GoogleFonts.plusJakartaSans(fontSize: 13, fontWeight: FontWeight.w700)),
                Text(money(line.item.basePrice), style: GoogleFonts.plusJakartaSans(fontSize: 11, color: OmniColors.muted)),
              ],
            ),
          ),
          // Qty controls
          Row(
            children: [
              _QtyBtn(icon: Icons.remove, onTap: () => onQty(-1)),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Text('${line.quantity}', style: mono.copyWith(fontSize: 16, fontWeight: FontWeight.w800)),
              ),
              _QtyBtn(icon: Icons.add, onTap: () => onQty(1)),
            ],
          ),
          const SizedBox(width: 8),
          Text(money(line.lineTotal), style: mono.copyWith(fontSize: 13, fontWeight: FontWeight.w800)),
          IconButton(
            icon: const Icon(Icons.close, size: 16, color: OmniColors.rose),
            onPressed: onRemove,
            padding: const EdgeInsets.all(4),
            constraints: const BoxConstraints(),
          ),
        ],
      ),
    );
  }
}

class _QtyBtn extends StatelessWidget {
  const _QtyBtn({required this.icon, required this.onTap});
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          border: Border.all(color: OmniColors.ink, width: 2),
          borderRadius: BorderRadius.circular(2),
        ),
        child: Icon(icon, size: 16),
      ),
    );
  }
}
