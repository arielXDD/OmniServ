import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../services/api_client.dart';
import '../services/device_data.dart';
import '../services/license.dart';
import '../services/license_service.dart';
import '../state/app_state.dart';
import '../theme/omni_theme.dart';
import 'activation_screen.dart';

/// Inicio del teléfono activado.
///
/// Los módulos visibles salen EXCLUSIVAMENTE de la licencia verificada con la clave
/// pública embebida (M1.7). Si la licencia venció sin sincronizar o el reloj fue
/// atrasado, los módulos quedan en solo lectura; si la firma no es válida, no se
/// muestra ninguno. Los módulos offline completos llegan en M2 en adelante.
class DeviceHomeScreen extends StatefulWidget {
  const DeviceHomeScreen({super.key, this.license});

  /// Para tests: licencia ya evaluada.
  final VerifiedLicense? license;

  @override
  State<DeviceHomeScreen> createState() => _DeviceHomeScreenState();
}

class _DeviceHomeScreenState extends State<DeviceHomeScreen> {
  static const moduleNames = {
    'inventory': ('Inventario', Icons.inventory_2_outlined),
    'pos': ('Punto de venta', Icons.point_of_sale),
    'agenda': ('Reservas y agenda', Icons.event_available_outlined),
    'crm': ('Clientes', Icons.people_outline),
  };

  VerifiedLicense? _license;
  int? _catalogCount;
  bool _syncing = false;
  String? _message;

  @override
  void initState() {
    super.initState();
    _license = widget.license;
    if (widget.license == null) {
      _loadLocal().then((_) => _sync());
    }
  }

  /// Sin red: evalúa la licencia guardada y lee el catálogo descargado.
  Future<void> _loadLocal() async {
    final s = api.device;
    if (s == null) return;
    final v = await licenseService.evaluate(s);
    final cat = await deviceData.loadCatalog();
    if (!mounted) return;
    setState(() {
      _license = v;
      _catalogCount = cat?['count'] as int?;
    });
  }

  /// Con red: renueva la licencia (y con ella la gracia offline).
  Future<void> _sync() async {
    setState(() {
      _syncing = true;
      _message = null;
    });
    try {
      final v = await licenseService.renew(api);
      if (!mounted) return;
      setState(() => _license = v);
    } on DeviceRevokedException catch (e) {
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => ActivationScreen(initialError: e.message)),
        (_) => false,
      );
      return;
    } catch (_) {
      if (mounted) setState(() => _message = 'Sin conexión: trabajando con la licencia guardada.');
    }
    if (mounted) setState(() => _syncing = false);
  }

  Widget _banner(String text, {required Color bg, required Color fg, Key? key}) => Container(
        key: key,
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(4)),
        child: Text(text, style: TextStyle(color: fg, fontWeight: FontWeight.w600)),
      );

  @override
  Widget build(BuildContext context) {
    context.watch<AppState>();
    final s = api.device;
    if (s == null && widget.license == null) return const ActivationScreen();
    final lic = _license;
    final now = DateTime.now().toUtc();
    final title = (lic?.tenantName.isNotEmpty ?? false) ? lic!.tenantName : (s?.tenantName ?? 'OmniServ');

    return Scaffold(
      backgroundColor: OmniColors.canvas,
      appBar: AppBar(
        title: Text(title),
        actions: [
          IconButton(
            tooltip: 'Sincronizar',
            icon: _syncing
                ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.sync),
            onPressed: _syncing || widget.license != null ? null : _sync,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          if (_message != null) _banner(_message!, bg: OmniColors.warnBg, fg: OmniColors.warnInk),
          if (lic == null)
            const Center(child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator()))
          else ...[
            if (lic.status == LicenseStatus.invalid)
              _banner(
                '${lic.reason ?? 'Licencia inválida.'} Sincroniza o pide un código nuevo al dueño del negocio.',
                bg: OmniColors.roseBg,
                fg: OmniColors.rose,
                key: const Key('license_invalid'),
              ),
            if (lic.status == LicenseStatus.readOnly)
              _banner('Solo lectura: ${lic.reason ?? ''}',
                  bg: OmniColors.warnBg, fg: OmniColors.warnInk, key: const Key('license_readonly')),
            if (lic.expiresSoon(now))
              _banner(
                'Sincroniza pronto: la licencia sin conexión vence el '
                '${lic.expiresAt!.toLocal().toString().substring(0, 16)}.',
                bg: OmniColors.warnBg,
                fg: OmniColors.warnInk,
                key: const Key('license_expiring'),
              ),
            Text('Módulos de este teléfono',
                style: GoogleFonts.plusJakartaSans(fontSize: 16, fontWeight: FontWeight.w700)),
            const SizedBox(height: 12),
            if (lic.visibleModules.isEmpty)
              const Text('No hay módulos habilitados en la licencia de este teléfono.')
            else
              for (final m in lic.visibleModules)
                Card(
                  key: Key('module_$m'),
                  child: ListTile(
                    enabled: lic.canOperate,
                    leading: Icon(moduleNames[m]?.$2 ?? Icons.extension_outlined),
                    title: Text(moduleNames[m]?.$1 ?? m),
                    subtitle: Text(
                      !lic.canOperate
                          ? 'Solo lectura hasta sincronizar'
                          : (m == 'inventory' || m == 'pos') && _catalogCount != null
                              ? '$_catalogCount productos descargados'
                              : 'Listo',
                    ),
                  ),
                ),
          ],
        ],
      ),
    );
  }
}
