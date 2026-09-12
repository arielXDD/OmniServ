import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../state/app_state.dart';
import '../../theme/omni_theme.dart';
import '../../widgets/widgets.dart';

class InventarioScreen extends StatefulWidget {
  const InventarioScreen({super.key});
  @override
  State<InventarioScreen> createState() => _InventarioScreenState();
}

class _InventarioScreenState extends State<InventarioScreen> {
  bool _onlyLow = false;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    var items = state.inventory;
    if (_onlyLow) items = items.where((i) => i.isLow).toList();

    return Scaffold(
      backgroundColor: OmniColors.canvas,
      appBar: AppBar(
        title: const Text('Inventario'),
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, thickness: 1, color: OmniColors.dividerStrong),
        ),
        actions: [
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
      body: RefreshIndicator(
        color: OmniColors.ink,
        onRefresh: () => state.loadAll(),
        child: items.isEmpty
            ? const Center(child: EmptyHint('Sin ítems en inventario.'))
            : ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
                itemCount: items.length,
                separatorBuilder: (_, __) => const Hairline(),
                itemBuilder: (_, i) {
                  final item = items[i];
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(item.name, style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700, fontSize: 14)),
                              Text('Min. ${item.minStock} ${item.unit}', style: GoogleFonts.plusJakartaSans(fontSize: 12, color: OmniColors.muted)),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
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
                            if (item.isLow)
                              const StatusPill('CRÍTICO', kind: 'danger')
                            else
                              const StatusPill('OK', kind: 'success'),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              ),
      ),
    );
  }
}
