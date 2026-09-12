import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../models/models.dart';
import '../../state/app_state.dart';
import '../../theme/omni_theme.dart';
import '../../utils/format.dart';
import '../../widgets/widgets.dart';

class ReportesScreen extends StatelessWidget {
  const ReportesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final r = state.overview;
    final mono = Theme.of(context).extension<OmniTokens>()!.mono;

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
              ...r!.recentSales.map((s) => _SaleRow(sale: s, mono: mono)),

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
  const _SaleRow({required this.sale, required this.mono});
  final RecentSale sale;
  final TextStyle mono;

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
              ],
            ),
          ),
          const Hairline(),
        ],
      );
}
