import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:omniserv_mobile/shared/models/models.dart';
import 'package:omniserv_mobile/modules/owner/app_state.dart';
import 'package:omniserv_mobile/shared/theme/omni_theme.dart';
import 'package:omniserv_mobile/shared/utils/format.dart';
import 'package:omniserv_mobile/shared/widgets/widgets.dart';


class HoyScreen extends StatefulWidget {
  const HoyScreen({super.key, required this.onCobrar, required this.onAgenda});
  final VoidCallback onCobrar;
  final VoidCallback onAgenda;

  @override
  State<HoyScreen> createState() => _HoyScreenState();
}

class _HoyScreenState extends State<HoyScreen> {
  bool _openingShift = false;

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
            const Text('Fondo inicial de efectivo', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: OmniColors.secondary)),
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
    setState(() => _openingShift = true);
    final amount = double.tryParse(ctrl.text) ?? 0;
    final state = context.read<AppState>();
    final err = await state.openShift(amount);
    if (!mounted) return;
    setState(() => _openingShift = false);
    if (err != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(err), backgroundColor: OmniColors.rose),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final r = state.overview;
    final s = state.shift;
    final mono = Theme.of(context).extension<OmniTokens>()!.mono;
    final todayAppts = state.todayAppointments;
    Appointment? nextAppt;
    try { nextAppt = state.nextAppointment; } catch (_) {}

    // Alertas del sistema
    final alerts = <_Alert>[];
    if (state.pendingOfflineCount > 0) {
      alerts.add(_Alert(
        '${state.pendingOfflineCount} venta(s) offline pendientes de sincronizar.',
        danger: false,
      ));
    }
    final pos = state.hasModule('pos');
    final agenda = state.hasModule('agenda');
    if (pos && s == null) alerts.add(const _Alert('No hay turno de caja. No se puede cobrar.', danger: true, navCobrar: true));
    final lowCount = r?.lowStockCount ?? 0;
    if (state.hasModule('inventory') && lowCount > 0) alerts.add(_Alert('$lowCount ítem${lowCount == 1 ? '' : 's'} en stock mínimo.', danger: false));
    final voids = (r?.recentSales ?? []).where((s) => s.status == 'voided').length;
    if (voids > 0) alerts.add(_Alert('$voids anulación${voids == 1 ? '' : 'es'} en tickets recientes.', danger: false));

    return RefreshIndicator(
      color: OmniColors.ink,
      onRefresh: () => state.loadAll(),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 40),
        children: [
          // ─── Estado del turno (solo con Cobrar y caja) ─
          if (pos) ...[
          _GateCard(
            hasShift: s != null,
            shift: s,
            onOpenShift: _openShift,
            onCobrar: widget.onCobrar,
            loading: _openingShift,
          ),

          const SizedBox(height: 16),
          const Hairline(),
          const SizedBox(height: 16),
          ],

          // ─── Alertas ─────────────────────────────────
          if (alerts.isNotEmpty) ...[
            ...alerts.map((a) => Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: _AlertBanner(a, onCobrar: widget.onCobrar),
            )),
            const SizedBox(height: 10),
          ],

          // ─── KPIs ────────────────────────────────────
          IntrinsicHeight(
            child: Row(
              children: [
                Expanded(child: _Stat(
                  label: 'Hoy cobrado',
                  value: money(r?.todaySalesTotal ?? 0),
                  hint: '${r?.todaySalesCount ?? 0} ticket${(r?.todaySalesCount ?? 0) == 1 ? '' : 's'}',
                  mono: mono,
                )),
                const VerticalDivider(width: 1, color: OmniColors.divider),
                if (agenda) ...[
                Expanded(child: _Stat(
                  label: 'Siguiente cita',
                  value: nextAppt != null ? timeHm(nextAppt.scheduledStart) : '—',
                  hint: nextAppt != null ? (nextAppt.notes.isNotEmpty ? nextAppt.notes : 'Cita') : 'Nada pendiente',
                  mono: mono,
                )),
                ],
                if (pos) ...[
                const VerticalDivider(width: 1, color: OmniColors.divider),
                Expanded(child: _Stat(
                  label: 'Caja (efectivo)',
                  value: s != null ? money(s.expectedAmount) : '—',
                  hint: s != null ? 'fondo + ventas' : 'sin turno',
                  mono: mono,
                )),
                ],
              ],
            ),
          ),

          const SizedBox(height: 16),
          const Hairline(),
          const SizedBox(height: 16),

          // ─── Agenda de hoy (solo con Agenda y citas) ──
          if (agenda) ...[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Agenda de hoy', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w800, fontSize: 14)),
              OutlinedButton(onPressed: widget.onAgenda, child: const Text('Abrir agenda')),
            ],
          ),
          const SizedBox(height: 8),
          if (todayAppts.isEmpty)
            const EmptyHint('No hay citas para hoy.')
          else
            ...todayAppts.map((a) => _ApptRow(a)),

          const SizedBox(height: 16),
          const Hairline(),
          const SizedBox(height: 16),
          ],

          // ─── Últimos tickets ──────────────────────────
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Últimos tickets', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w800, fontSize: 14)),
            ],
          ),
          const SizedBox(height: 8),
          if ((r?.recentSales ?? []).isEmpty)
            const EmptyHint('Aún no hay ventas hoy.')
          else
            ...(r!.recentSales.take(8)).map((s) => _SaleRow(s, mono: mono)),

          // ─── Stock bajo ───────────────────────────────
          if (state.hasModule('inventory') && (r?.lowStockItems ?? []).isNotEmpty) ...[
            const SizedBox(height: 16),
            const Hairline(),
            const SizedBox(height: 16),
            Text('Stock crítico', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w800, fontSize: 14)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: (r!.lowStockItems).map((i) => _StockChip(
                name: i['name'] ?? '',
                qty: '${i['quantity'] ?? 0}/${i['min_stock'] ?? 0}',
              )).toList(),
            ),
          ],
        ],
      ),
    );
  }
}

// ─── Sub-widgets ──────────────────────────────────────────────────────────────

class _Alert {
  final String text;
  final bool danger;
  final bool navCobrar;
  const _Alert(this.text, {this.danger = false, this.navCobrar = false});
}

class _AlertBanner extends StatelessWidget {
  const _AlertBanner(this.alert, {required this.onCobrar});
  final _Alert alert;
  final VoidCallback onCobrar;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: alert.navCobrar ? onCobrar : null,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: alert.danger ? OmniColors.roseBg : OmniColors.warnBg,
          border: Border.all(color: alert.danger ? OmniColors.roseBorder : OmniColors.warnBorder),
          borderRadius: BorderRadius.circular(2),
        ),
        child: Text(
          alert.text,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: alert.danger ? OmniColors.rose : OmniColors.warnInk,
          ),
        ),
      ),
    );
  }
}

class _GateCard extends StatelessWidget {
  const _GateCard({
    required this.hasShift,
    required this.shift,
    required this.onOpenShift,
    required this.onCobrar,
    required this.loading,
  });
  final bool hasShift;
  final dynamic shift;
  final VoidCallback onOpenShift;
  final VoidCallback onCobrar;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Kicker(hasShift ? 'Listo para cobrar' : 'Caja cerrada'),
        const SizedBox(height: 4),
        Text(
          hasShift ? 'Turno abierto' : 'No se puede cobrar todavía',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 24,
            fontWeight: FontWeight.w800,
            color: hasShift ? OmniColors.ink : OmniColors.rose,
            height: 1.15,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          hasShift
              ? 'Fondo inicial registrado · efectivo monitoreado'
              : 'Abre turno con el fondo del día. El servidor valida cada venta.',
          style: GoogleFonts.plusJakartaSans(fontSize: 13, color: OmniColors.secondary),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            if (!hasShift) ...[
              FilledButton(
                onPressed: loading ? null : onOpenShift,
                child: loading
                    ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                    : const Text('Abrir turno'),
              ),
              const SizedBox(width: 8),
            ],
            OutlinedButton(onPressed: onCobrar, child: Text(hasShift ? 'Ir a cobrar' : 'Ver POS')),
          ],
        ),
      ],
    );
  }
}

// ignore: non_constant_identifier_names
Widget _StatWidget({required String label, required String value, required String hint, required TextStyle mono}) {
  return Padding(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label.toUpperCase(),
          style: GoogleFonts.plusJakartaSans(fontSize: 10, fontWeight: FontWeight.w700, letterSpacing: 0.7, color: OmniColors.muted),
        ),
        const SizedBox(height: 4),
        Text(value, style: mono.copyWith(fontSize: 18, fontWeight: FontWeight.w800)),
        Text(hint, style: GoogleFonts.plusJakartaSans(fontSize: 11, color: OmniColors.secondary)),
      ],
    ),
  );
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value, required this.hint, required this.mono});
  final String label, value, hint;
  final TextStyle mono;

  @override
  Widget build(BuildContext context) => _StatWidget(label: label, value: value, hint: hint, mono: mono);
}

class _ApptRow extends StatelessWidget {
  const _ApptRow(this.appt);
  final Appointment appt;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Row(
            children: [
              Text(
                timeHm(appt.scheduledStart),
                style: GoogleFonts.jetBrainsMono(fontSize: 12, color: OmniColors.muted),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      appt.notes.isNotEmpty ? appt.notes : 'Cita',
                      style: GoogleFonts.plusJakartaSans(fontSize: 13, fontWeight: FontWeight.w700),
                    ),
                    Text(
                      appt.staffName,
                      style: GoogleFonts.plusJakartaSans(fontSize: 11, color: OmniColors.muted),
                    ),
                  ],
                ),
              ),
              StatusPill(apptStatusLabel(appt.status), kind: _apptKind(appt.status)),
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
      case 'confirmed': return 'neutral';
      default: return 'neutral';
    }
  }
}

class _SaleRow extends StatelessWidget {
  const _SaleRow(this.sale, {required this.mono});
  final RecentSale sale;
  final TextStyle mono;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Row(
            children: [
              Text(
                '#${sale.ticketNumber}',
                style: mono.copyWith(fontSize: 12, color: OmniColors.muted),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      sale.itemSummary,
                      style: GoogleFonts.plusJakartaSans(fontSize: 13, fontWeight: FontWeight.w700),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      '${sale.customerName} · ${timeHm(sale.createdAt)}',
                      style: GoogleFonts.plusJakartaSans(fontSize: 11, color: OmniColors.muted),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              StatusPill(payLabel(sale.payMethod), kind: _payKind(sale.payMethod)),
              const SizedBox(width: 8),
              Text(money(sale.total), style: mono.copyWith(fontSize: 13, fontWeight: FontWeight.w800)),
            ],
          ),
        ),
        const Hairline(),
      ],
    );
  }

  String _payKind(String m) {
    switch (m) {
      case 'cash': return 'success';
      case 'card': return 'neutral';
      default: return 'neutral';
    }
  }
}

class _StockChip extends StatelessWidget {
  const _StockChip({required this.name, required this.qty});
  final String name, qty;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: OmniColors.roseBg,
          border: Border.all(color: OmniColors.roseBorder),
          borderRadius: BorderRadius.circular(2),
        ),
        child: RichText(
          text: TextSpan(
            style: const TextStyle(fontSize: 12, color: OmniColors.rose),
            children: [
              TextSpan(text: name, style: const TextStyle(fontWeight: FontWeight.w600)),
              TextSpan(
                text: '  $qty',
                style: const TextStyle(fontFamily: 'JetBrains Mono', fontWeight: FontWeight.w800),
              ),
            ],
          ),
        ),
      );
}

// ignore: unused_element
class _SizedBox extends SizedBox {
  const _SizedBox({double? w, double? h}) : super(width: w, height: h);
}
