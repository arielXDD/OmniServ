import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:omniserv_mobile/shared/models/models.dart';
import 'package:omniserv_mobile/modules/owner/app_state.dart';
import 'package:omniserv_mobile/shared/theme/omni_theme.dart';
import 'package:omniserv_mobile/shared/utils/format.dart';
import 'package:omniserv_mobile/shared/widgets/widgets.dart';
import 'package:omniserv_mobile/modules/pos/ticket_modal.dart';
import 'package:omniserv_mobile/modules/pos/ticket_service.dart';

class ReportesScreen extends StatelessWidget {
  const ReportesScreen({super.key});

  void _confirmVoid(BuildContext context, RecentSale sale) {
    final reasonCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Anular ticket #${sale.ticketNumber}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Esta acción creará un evento de anulación (sale_voids) auditado. El ticket original permanece en el historial.',
              style: GoogleFonts.plusJakartaSans(fontSize: 13, color: OmniColors.muted),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: reasonCtrl,
              decoration: const InputDecoration(
                labelText: 'Motivo de anulación (opcional)',
                hintText: 'Ej. Error en cobro / Devolución',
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
            style: FilledButton.styleFrom(backgroundColor: OmniColors.rose),
            onPressed: () async {
              Navigator.pop(ctx);
              final state = context.read<AppState>();
              final err = await state.voidSale(sale.id, reason: reasonCtrl.text.trim());
              if (err != null && context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(err), backgroundColor: OmniColors.rose),
                );
              } else if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Ticket anulado con éxito'), backgroundColor: OmniColors.cash),
                );
              }
            },
            child: const Text('Confirmar anulación'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final r = state.overview;
    final mono = Theme.of(context).extension<OmniTokens>()!.mono;
    final canVoid = state.user?.role == 'owner' || state.user?.role == 'admin';

    return Scaffold(
      backgroundColor: OmniColors.canvas,
      appBar: AppBar(
        title: const Text('Reportes'),
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, thickness: 1, color: OmniColors.dividerStrong),
        ),
      ),
      body: RefreshIndicator(
        color: OmniColors.ink,
        onRefresh: () => state.loadAll(),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
          children: [
            // KPIs principales
            const Kicker('Resumen de hoy'),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(child: _KpiCard(
                  label: 'Total cobrado',
                  value: money(r?.todaySalesTotal ?? 0),
                  mono: mono,
                )),
                const SizedBox(width: 12),
                Expanded(child: _KpiCard(
                  label: 'Tickets',
                  value: '${r?.todaySalesCount ?? 0}',
                  mono: mono,
                )),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(child: _KpiCard(
                  label: 'Caja esperada',
                  value: money((r?.shift['expected_amount'] ?? 0).toDouble()),
                  mono: mono,
                )),
                const SizedBox(width: 12),
                Expanded(child: _KpiCard(
                  label: 'Stock crítico',
                  value: '${r?.lowStockCount ?? 0} ítems',
                  mono: mono,
                  danger: (r?.lowStockCount ?? 0) > 0,
                )),
              ],
            ),

            const SizedBox(height: 24),
            const Hairline(),
            const SizedBox(height: 16),

            // Ventas recientes
            const Kicker('Ventas recientes'),
            const SizedBox(height: 12),
            if ((r?.recentSales ?? []).isEmpty)
              const EmptyHint('Sin ventas registradas.')
            else
              ...r!.recentSales.map((s) => _SaleRow(
                    sale: s,
                    mono: mono,
                    canVoid: canVoid,
                    onVoid: () => _confirmVoid(context, s),
                  )),

            const SizedBox(height: 24),
            const Hairline(),
            const SizedBox(height: 16),

            // Stock crítico
            if ((r?.lowStockItems ?? []).isNotEmpty) ...[
              const Kicker('Items en stock crítico'),
              const SizedBox(height: 12),
              ...r!.lowStockItems.map((i) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(i['name'] ?? '', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600, fontSize: 13)),
                    ),
                    Text(
                      '${i['quantity'] ?? 0} / ${i['min_stock'] ?? 0}',
                      style: GoogleFonts.jetBrainsMono(fontSize: 13, fontWeight: FontWeight.w800, color: OmniColors.rose),
                    ),
                  ],
                ),
              )),
            ],
          ],
        ),
      ),
    );
  }
}

class _KpiCard extends StatelessWidget {
  const _KpiCard({required this.label, required this.value, required this.mono, this.danger = false});
  final String label, value;
  final TextStyle mono;
  final bool danger;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: OmniColors.dividerStrong),
          borderRadius: BorderRadius.circular(2),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label.toUpperCase(),
              style: GoogleFonts.plusJakartaSans(fontSize: 10, fontWeight: FontWeight.w700, letterSpacing: 0.7, color: OmniColors.muted),
            ),
            const SizedBox(height: 6),
            Text(
              value,
              style: mono.copyWith(fontSize: 20, fontWeight: FontWeight.w800, color: danger ? OmniColors.rose : OmniColors.ink),
            ),
          ],
        ),
      );
}

class _SaleRow extends StatelessWidget {
  const _SaleRow({
    required this.sale,
    required this.mono,
    required this.canVoid,
    required this.onVoid,
  });

  final RecentSale sale;
  final TextStyle mono;
  final bool canVoid;
  final VoidCallback onVoid;

  @override
  Widget build(BuildContext context) => Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Row(
              children: [
                Text('#${sale.ticketNumber}', style: mono.copyWith(fontSize: 11, color: OmniColors.muted)),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(sale.itemSummary, style: GoogleFonts.plusJakartaSans(fontSize: 13, fontWeight: FontWeight.w700), maxLines: 1, overflow: TextOverflow.ellipsis),
                      Text('${sale.customerName} · ${timeHm(sale.createdAt)}', style: GoogleFonts.plusJakartaSans(fontSize: 11, color: OmniColors.muted)),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                StatusPill(payLabel(sale.payMethod)),
                const SizedBox(width: 8),
                Text(money(sale.total), style: mono.copyWith(fontSize: 13, fontWeight: FontWeight.w800)),
                const SizedBox(width: 4),
                IconButton(
                  icon: const Icon(Icons.receipt_long_outlined, size: 18, color: OmniColors.ink),
                  tooltip: 'Ver / Reimprimir ticket',
                  onPressed: () {
                    final appState = context.read<AppState>();
                    final ticket = TicketData(
                      ticketNumber: sale.ticketNumber,
                      date: DateTime.tryParse(sale.createdAt) ?? DateTime.now(),
                      cashierName: appState.user?.name ?? 'Cajero',
                      customerName: sale.customerName,
                      items: [
                        TicketItem(
                          name: sale.itemSummary,
                          quantity: 1,
                          unitPrice: sale.total,
                          lineTotal: sale.total,
                        ),
                      ],
                      subtotal: sale.total,
                      total: sale.total,
                      payMethod: sale.payMethod,
                    );
                    showTicketModal(context, ticket);
                  },
                ),
                if (canVoid && sale.status != 'voided') ...[
                  IconButton(
                    icon: const Icon(Icons.cancel_outlined, size: 18, color: OmniColors.rose),
                    tooltip: 'Anular ticket',
                    onPressed: onVoid,
                  ),
                ],
              ],
            ),
          ),
          const Hairline(),
        ],
      );
}
