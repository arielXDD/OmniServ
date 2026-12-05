import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import 'package:omniserv_mobile/core/plantilla.dart';
import 'package:omniserv_mobile/core/auth/employee_session.dart';
import 'package:omniserv_mobile/core/device_runtime.dart';
import 'package:omniserv_mobile/core/net/api_client.dart';
import 'package:omniserv_mobile/core/license/license.dart';
import 'package:omniserv_mobile/core/license/license_service.dart';
import 'package:omniserv_mobile/core/membership.dart';
import 'package:omniserv_mobile/modules/owner/app_state.dart';
import 'package:omniserv_mobile/shared/theme/omni_theme.dart';
import 'package:omniserv_mobile/modules/activation/activation_screen.dart';
import 'package:omniserv_mobile/modules/inventory/device_catalog_screen.dart';
import 'package:omniserv_mobile/modules/payments/transfer_qr.dart';
import 'package:omniserv_mobile/modules/help/manual_screen.dart';
import 'package:omniserv_mobile/modules/kitchen/comanda_screen.dart';
import 'package:omniserv_mobile/modules/delivery/ruta_screen.dart';

/// Inicio del teléfono activado.
///
/// Los módulos visibles salen EXCLUSIVAMENTE de la licencia verificada con la clave
/// pública embebida (M1.7). Si la licencia venció sin sincronizar o el reloj fue
/// atrasado, los módulos quedan en solo lectura; si la firma no es válida, no se
/// muestra ninguno. Arriba se ve el empleado que lo usa (M2.4) y el estado de la
/// sincronización (M2.2/M2.3).
class DeviceHomeScreen extends StatefulWidget {
  const DeviceHomeScreen({super.key, this.license, this.session});

  /// Para tests: licencia ya evaluada.
  final VerifiedLicense? license;

  /// Empleado identificado con PIN (null en tests).
  final EmployeeSession? session;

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
  int _pending = 0;
  DateTime? _lastSync;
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

  /// Sin red: evalúa la licencia guardada y lee lo que hay en la base local.
  Future<void> _loadLocal() async {
    final s = api.device;
    if (s == null) return;
    final v = await licenseService.evaluate(s);
    final db = await deviceRuntime.db;
    final count = await db.catalogCount();
    final pending = await db.pendingOutboxCount();
    final last = await (await deviceRuntime.sync).lastSyncAt();
    if (!mounted) return;
    setState(() {
      _license = v;
      _catalogCount = count;
      _pending = pending;
      _lastSync = last;
    });
  }

  /// Con red: renueva la licencia, sube lo pendiente y baja los cambios.
  Future<void> _sync() async {
    setState(() {
      _syncing = true;
      _message = null;
    });
    try {
      final report = await (await deviceRuntime.sync).run();
      await widget.session?.revalidate();
      if (!mounted) return;
      if (!report.ok) {
        setState(() => _message = 'Sin conexión: se trabaja con los datos guardados. ${report.error ?? ''}');
      } else if (report.rejected > 0) {
        setState(() => _message = '${report.rejected} acción(es) fueron rechazadas por el servidor.');
      }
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
    await _loadLocal();
    if (mounted) setState(() => _syncing = false);
  }

  Future<void> _openModule(String m) async {
    if (m == 'inventory' || m == 'pos') {
      final db = await deviceRuntime.db;
      if (!mounted) return;
      await Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => DeviceCatalogScreen(db: db, mode: m == 'pos' ? CatalogMode.pos : CatalogMode.inventory),
      ));
      return;
    }
    // Agenda/reservas (M5) y clientes todavía no tienen pantalla en el teléfono activado.
    await showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(moduleNames[m]?.$1 ?? m, style: Theme.of(ctx).textTheme.titleLarge),
            const SizedBox(height: 8),
            Text(m == 'agenda'
                ? 'La bandeja de reservas (aceptar, reprogramar o rechazar) llega en la siguiente fase. '
                    'Mientras tanto, la agenda se maneja desde el panel web o entrando con correo.'
                : 'La consulta y alta de clientes desde este teléfono llega en una fase próxima. '
                    'Mientras tanto, usa el panel web o entra con correo.'),
          ],
        ),
      ),
    );
  }

  String _ago(DateTime? t) {
    if (t == null) return 'nunca';
    final d = DateTime.now().difference(t.toLocal());
    if (d.inMinutes < 1) return 'hace un momento';
    if (d.inHours < 1) return 'hace ${d.inMinutes} min';
    if (d.inDays < 1) return 'hace ${d.inHours} h';
    return 'hace ${d.inDays} días';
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
            tooltip: 'Manual de usuario',
            icon: const Icon(Icons.help_outline),
            onPressed: () => ManualScreen.open(context),
          ),
          if (widget.session != null)
            IconButton(
              key: const Key('lock_button'),
              tooltip: 'Bloquear (cambiar de empleado)',
              icon: const Icon(Icons.lock_outline),
              onPressed: widget.session!.lock,
            ),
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
          if (widget.session?.current != null)
            Card(
              child: ListTile(
                key: const Key('current_employee'),
                leading: const Icon(Icons.badge_outlined),
                title: Text(widget.session!.current!.fullName),
                subtitle: Text(
                  'Pendientes de enviar: $_pending · Última sincronización: ${_ago(_lastSync)}',
                ),
              ),
            ),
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
                    // En solo lectura se puede consultar (no modificar).
                    enabled: lic.status != LicenseStatus.invalid,
                    onTap: () => _openModule(m),
                    trailing: const Icon(Icons.chevron_right),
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
            const SizedBox(height: 8),
            Card(
              child: ListTile(
                leading: const Icon(Icons.qr_code_2),
                title: const Text('Cobro por transferencia (QR)'),
                subtitle: const Text('Muestra la CLABE del negocio al cliente'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const TransferQrScreen())),
              ),
            ),
            if (lic.visibleModules.contains('pos') && plantillaActual.muestraComanda)
              Card(
                child: ListTile(
                  leading: const Icon(Icons.restaurant_menu),
                  title: const Text('Comanda de cocina'),
                  subtitle: const Text('Platillos por mesa'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ComandaScreen())),
                ),
              ),
            if (plantillaActual.muestraRuta)
            Card(
              child: ListTile(
                leading: const Icon(Icons.local_shipping_outlined),
                title: const Text('Ruta de reparto'),
                subtitle: const Text('Paradas del día y entregas'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const RutaScreen())),
              ),
            ),
            // Funciones que no tiene este teléfono, con su precio (D.15).
            if (lic.status != LicenseStatus.invalid &&
                featureCatalog.any((f) => !lic.visibleModules.contains(f.id))) ...[
              const SizedBox(height: 24),
              Text('Más funciones',
                  style: GoogleFonts.plusJakartaSans(fontSize: 16, fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              const Text('El dueño del negocio puede agregarlas a la membresía desde la app (Más › Más funciones).'),
              const SizedBox(height: 8),
              for (final f in featureCatalog)
                if (!lic.visibleModules.contains(f.id))
                  ListTile(
                    key: Key('extra_${f.id}'),
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(f.icon, color: OmniColors.muted),
                    title: Text(f.name),
                    subtitle: Text(f.description),
                    trailing: Text('+${centsLabel(f.monthlyCents)}/mes',
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                  ),
            ],
          ],
        ],
      ),
    );
  }
}
