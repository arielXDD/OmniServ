import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import 'package:omniserv_mobile/core/membership.dart';
import 'package:omniserv_mobile/core/plantilla.dart';
import 'package:omniserv_mobile/modules/owner/app_state.dart';
import 'package:omniserv_mobile/shared/theme/omni_theme.dart';
import 'package:omniserv_mobile/shared/widgets/widgets.dart';

/// "Más funciones" (D.15): lo que tiene la membresía, lo que se puede agregar con su
/// precio mensual y la solicitud de compra. El precio lo calcula el servidor.
class MasFuncionesScreen extends StatefulWidget {
  const MasFuncionesScreen({super.key});

  @override
  State<MasFuncionesScreen> createState() => _MasFuncionesScreenState();
}

class _MasFuncionesScreenState extends State<MasFuncionesScreen> {
  final _selected = <String>{};
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => context.read<AppState>().loadMembership(),
    );
  }

  void _snack(String msg, {bool error = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: error ? OmniColors.rose : OmniColors.ink,
      ),
    );
  }

  Future<void> _run(Future<void> Function() fn) async {
    setState(() => _busy = true);
    try {
      await fn();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Agrega lo elegido: crea las solicitudes y, en desarrollo, ofrece el pago simulado.
  Future<void> _agregar() => _run(() async {
    final state = context.read<AppState>();
    final ids = _selected.toList();
    final err = await state.requestFeatures(ids);
    if (err != null) return _snack(err, error: true);
    _selected.clear();
    final pending = [
      for (final f in state.membership.available)
        if (ids.contains(f.id) && f.pending) f,
    ];
    await _pagar(pending);
  });

  Future<void> _pagar(List<FeatureOffer> pending) async {
    final state = context.read<AppState>();
    if (pending.isEmpty) return;
    if (!state.membership.devPayment) {
      _snack(
        'Solicitud enviada. La función se activa al confirmarse el pago de tu membresía.',
      );
      return;
    }
    final total = pending.fold<int>(0, (s, f) => s + f.monthlyCents);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
        title: Text(
          'Pago simulado',
          style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w800),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Servidor de pruebas sin Mercado Pago: el cobro no es real.',
            ),
            const SizedBox(height: 12),
            for (final f in pending)
              Text('• ${f.name}  +${centsLabel(f.monthlyCents)}/mes'),
            const SizedBox(height: 8),
            Text(
              'Se suma a tu membresía: +${centsLabel(total)}/mes más IVA',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Dejar pendiente'),
          ),
          FilledButton(
            key: const Key('aprobar_pago'),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Aprobar pago'),
          ),
        ],
      ),
    );
    if (ok != true) {
      _snack('Quedó pendiente de pago.');
      return;
    }
    final err = await state.approveSimulated([
      for (final f in pending) f.requestId!,
    ]);
    if (err != null) return _snack(err, error: true);
    _snack(
      pending.length == 1
          ? '${pending.first.name} ya está activa.'
          : 'Funciones activadas.',
    );
  }

  Future<void> _quitar(FeatureOffer f) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
        title: Text(
          'Quitar ${f.name}',
          style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w800),
        ),
        content: Text(
          'Dejará de verse en la app y tu membresía baja ${centsLabel(f.monthlyCents)} al mes. '
          'Los datos no se borran: si la vuelves a agregar, siguen ahí.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: OmniColors.rose),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Quitar'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    await _run(() async {
      final err = await context.read<AppState>().removeFeature(f.id);
      _snack(err ?? '${f.name} se quitó de tu membresía.', error: err != null);
    });
  }

  @override
  Widget build(BuildContext context) {
    final m = context.watch<AppState>().membership;
    final available = m.available;
    final selectedCents = available
        .where((f) => _selected.contains(f.id))
        .fold<int>(0, (s, f) => s + f.monthlyCents);

    return Scaffold(
      backgroundColor: OmniColors.canvas,
      appBar: AppBar(title: const Text('Más funciones')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 120),
        children: [
          Text(
            'Tu plantilla: ${plantillaActual.appName}',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 12,
              color: OmniColors.secondary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Membresía actual: ${centsLabel(m.activeMonthlyCents)}/mes',
            key: const Key('membresia_actual'),
            style: GoogleFonts.plusJakartaSans(
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
          Text(
            'Precios sin IVA (${(m.taxRate * 100).round()}%).',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 12,
              color: OmniColors.muted,
            ),
          ),
          if (!m.canManage) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              color: OmniColors.warnBg,
              child: const Text(
                'Solo el dueño del negocio puede agregar o quitar funciones.',
                style: TextStyle(
                  color: OmniColors.warnInk,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
          const SizedBox(height: 20),
          const Kicker('En tu membresía'),
          for (final f in m.active) ...[
            ListTile(
              key: Key('activa_${f.id}'),
              contentPadding: EdgeInsets.zero,
              leading: Icon(f.icon, color: OmniColors.cash),
              title: Text(
                f.name,
                style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700),
              ),
              subtitle: Text(
                '${centsLabel(f.monthlyCents)}/mes · ${f.description}',
              ),
              trailing: m.canManage && m.active.length > 1
                  ? TextButton(
                      key: Key('quitar_${f.id}'),
                      onPressed: _busy ? null : () => _quitar(f),
                      child: const Text('Quitar'),
                    )
                  : null,
            ),
            const Hairline(),
          ],
          const SizedBox(height: 24),
          const Kicker('Agrega más funciones'),
          if (available.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Text('Ya tienes todas las funciones de la app.'),
            ),
          for (final f in available) ...[
            if (f.pending)
              ListTile(
                key: Key('pendiente_${f.id}'),
                contentPadding: EdgeInsets.zero,
                leading: Icon(f.icon, color: OmniColors.warnInk),
                title: Text(
                  f.name,
                  style: GoogleFonts.plusJakartaSans(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                subtitle: Text(
                  '+${centsLabel(f.monthlyCents)}/mes · Pendiente de pago',
                ),
                trailing: m.canManage
                    ? Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (m.devPayment)
                            TextButton(
                              onPressed: _busy
                                  ? null
                                  : () => _run(() => _pagar([f])),
                              child: const Text('Pagar'),
                            ),
                          IconButton(
                            tooltip: 'Cancelar solicitud',
                            icon: const Icon(Icons.close, size: 18),
                            onPressed: _busy
                                ? null
                                : () => _run(() async {
                                    final err = await context
                                        .read<AppState>()
                                        .cancelRequest(f.requestId!);
                                    if (err != null) _snack(err, error: true);
                                  }),
                          ),
                        ],
                      )
                    : null,
              )
            else
              CheckboxListTile(
                key: Key('agregar_${f.id}'),
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.trailing,
                value: _selected.contains(f.id),
                onChanged: !m.canManage || _busy
                    ? null
                    : (v) => setState(
                        () => v == true
                            ? _selected.add(f.id)
                            : _selected.remove(f.id),
                      ),
                secondary: Icon(f.icon, color: OmniColors.ink),
                title: Text(
                  f.name,
                  style: GoogleFonts.plusJakartaSans(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                subtitle: Text(
                  '+${centsLabel(f.monthlyCents)}/mes · ${f.description}',
                ),
              ),
            const Hairline(),
          ],
        ],
      ),
      bottomNavigationBar: _selected.isEmpty
          ? null
          : SafeArea(
              child: Container(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  border: Border(
                    top: BorderSide(color: OmniColors.dividerStrong),
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Tu membresía pasa de ${centsLabel(m.activeMonthlyCents)} a '
                      '${centsLabel(m.activeMonthlyCents + selectedCents)} al mes',
                      key: const Key('membresia_nueva'),
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    FilledButton(
                      key: const Key('agregar_membresia'),
                      onPressed: _busy ? null : _agregar,
                      child: Text(
                        'Agregar a mi membresía (+${centsLabel(selectedCents)}/mes)',
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
