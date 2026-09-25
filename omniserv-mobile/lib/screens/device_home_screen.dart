import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../services/api_client.dart';
import '../state/app_state.dart';
import '../theme/omni_theme.dart';
import 'activation_screen.dart';

/// Inicio del teléfono activado (M1.5).
///
/// Por ahora muestra el negocio y los módulos habilitados por la licencia.
/// La descarga con progreso (M1.6), la verificación de la licencia con la clave
/// pública (M1.7) y los módulos offline (M2 en adelante) se construyen sobre esta pantalla.
class DeviceHomeScreen extends StatefulWidget {
  const DeviceHomeScreen({super.key});

  @override
  State<DeviceHomeScreen> createState() => _DeviceHomeScreenState();
}

class _DeviceHomeScreenState extends State<DeviceHomeScreen> {
  static const _moduleNames = {
    'inventory': ('Inventario', Icons.inventory_2_outlined),
    'pos': ('Punto de venta', Icons.point_of_sale),
    'agenda': ('Reservas y agenda', Icons.event_available_outlined),
    'crm': ('Clientes', Icons.people_outline),
  };

  bool _syncing = false;
  String? _message;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  /// Pide al servidor el estado actual del dispositivo; si fue desvinculado,
  /// el ApiClient borra la sesión y se vuelve a la pantalla de activación.
  Future<void> _refresh() async {
    setState(() {
      _syncing = true;
      _message = null;
    });
    try {
      final data = await api.get('/device/me') as Map<String, dynamic>;
      final s = api.device;
      if (s != null) {
        final mods = ((data['modules'] as List?) ?? const []).cast<String>();
        await api.saveDeviceSession(s.copyWith(modules: mods));
      }
    } on DeviceRevokedException catch (e) {
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => ActivationScreen(initialError: e.message)),
        (_) => false,
      );
      return;
    } catch (_) {
      _message = 'Sin conexión: se muestran los datos guardados.';
    }
    if (mounted) setState(() => _syncing = false);
  }

  @override
  Widget build(BuildContext context) {
    context.watch<AppState>();
    final s = api.device;
    if (s == null) return const ActivationScreen();
    return Scaffold(
      backgroundColor: OmniColors.canvas,
      appBar: AppBar(
        title: Text(s.tenantName.isEmpty ? 'OmniServ' : s.tenantName),
        actions: [
          IconButton(
            tooltip: 'Actualizar',
            icon: _syncing
                ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.sync),
            onPressed: _syncing ? null : _refresh,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text('Módulos de este teléfono',
              style: GoogleFonts.plusJakartaSans(fontSize: 16, fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          if (_message != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(_message!, style: const TextStyle(color: OmniColors.warnInk)),
            ),
          if (s.modules.isEmpty)
            const Text('La licencia no tiene módulos activos. Consulta al dueño del negocio.')
          else
            for (final m in s.modules)
              Card(
                key: Key('module_$m'),
                child: ListTile(
                  leading: Icon(_moduleNames[m]?.$2 ?? Icons.extension_outlined),
                  title: Text(_moduleNames[m]?.$1 ?? m),
                  subtitle: const Text('Se habilita al terminar la descarga'),
                ),
              ),
        ],
      ),
    );
  }
}
