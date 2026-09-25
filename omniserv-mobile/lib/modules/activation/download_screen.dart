import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:omniserv_mobile/core/device_runtime.dart';
import 'package:omniserv_mobile/core/net/api_client.dart';
import 'package:omniserv_mobile/core/license/license_service.dart';
import 'package:omniserv_mobile/shared/theme/omni_theme.dart';
import 'package:omniserv_mobile/modules/activation/activation_screen.dart';
import 'package:omniserv_mobile/modules/device/device_shell.dart';

enum StepState { pending, running, done, failed, skipped }

class DownloadStep {
  DownloadStep(this.id, this.title, this.run);

  final String id;
  final String title;

  /// Ejecuta el paso. Devuelve false si no aplica (se marca como omitido).
  final Future<bool> Function() run;

  StepState state = StepState.pending;
  String? error;
}

/// Pantalla de descarga inicial tras activar el teléfono (M1.6):
/// 1. Configuración del negocio · 2. Licencia (verificada, M1.7) · 3. Empleados y
/// catálogo a la base local cifrada (M2.1, primer `/device/sync/pull`, M2.3).
class DownloadScreen extends StatefulWidget {
  const DownloadScreen({super.key, this.stepsOverride, this.onFinished});

  /// Para tests: pasos simulados.
  final List<DownloadStep>? stepsOverride;

  /// Para tests: qué hacer al terminar (por defecto, ir al inicio del dispositivo).
  final VoidCallback? onFinished;

  @override
  State<DownloadScreen> createState() => _DownloadScreenState();
}

class _DownloadScreenState extends State<DownloadScreen> {
  late final List<DownloadStep> _steps = widget.stepsOverride ?? _defaultSteps();
  bool _running = false;

  List<DownloadStep> _defaultSteps() => [
        DownloadStep('config', 'Configuración del negocio', () async {
          await api.get('/device/me');
          return true;
        }),
        DownloadStep('license', 'Licencia y módulos', () async {
          final v = await licenseService.renew(api);
          if (!v.isValid) throw Exception(v.reason ?? 'Licencia inválida');
          return true;
        }),
        DownloadStep('data', 'Empleados y catálogo', () async {
          // Descarga completa a la base cifrada (sin cursor: primera vez).
          await (await deviceRuntime.sync).pull();
          return true;
        }),
      ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _runFrom(0));
  }

  int get _completed => _steps.where((s) => s.state == StepState.done || s.state == StepState.skipped).length;

  Future<void> _runFrom(int start) async {
    if (_running) return;
    setState(() => _running = true);
    for (var i = start; i < _steps.length; i++) {
      final step = _steps[i];
      if (step.state == StepState.done || step.state == StepState.skipped) continue;
      setState(() {
        step.state = StepState.running;
        step.error = null;
      });
      try {
        final applied = await step.run();
        if (!mounted) return;
        setState(() => step.state = applied ? StepState.done : StepState.skipped);
      } on DeviceRevokedException catch (e) {
        if (!mounted) return;
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => ActivationScreen(initialError: e.message)),
          (_) => false,
        );
        return;
      } catch (e) {
        if (!mounted) return;
        setState(() {
          step.state = StepState.failed;
          step.error = e is ApiException ? e.message : 'Sin conexión o error del servidor. Reintenta.';
          _running = false;
        });
        return;
      }
    }
    if (!mounted) return;
    setState(() => _running = false);
    final s = api.device;
    if (widget.stepsOverride == null && s != null) await deviceRuntime.markDownloadDone(s.deviceId);
    if (!mounted) return;
    if (widget.onFinished != null) {
      widget.onFinished!();
    } else {
      Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const DeviceShell()));
    }
  }

  Widget _icon(StepState st) => switch (st) {
        StepState.pending => const Icon(Icons.radio_button_unchecked, color: OmniColors.muted),
        StepState.running =>
          const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2)),
        StepState.done => const Icon(Icons.check_circle, color: OmniColors.cash),
        StepState.skipped => const Icon(Icons.remove_circle_outline, color: OmniColors.muted),
        StepState.failed => const Icon(Icons.error, color: OmniColors.rose),
      };

  @override
  Widget build(BuildContext context) {
    final failedIndex = _steps.indexWhere((s) => s.state == StepState.failed);
    return Scaffold(
      backgroundColor: OmniColors.canvas,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('Preparando tu teléfono',
                      style: GoogleFonts.plusJakartaSans(fontSize: 20, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 6),
                  Text(api.device?.tenantName ?? '',
                      style: const TextStyle(color: OmniColors.secondary)),
                  const SizedBox(height: 20),
                  LinearProgressIndicator(
                    key: const Key('download_progress'),
                    value: _steps.isEmpty ? 1 : _completed / _steps.length,
                    minHeight: 6,
                  ),
                  const SizedBox(height: 16),
                  for (final s in _steps)
                    ListTile(
                      key: Key('step_${s.id}'),
                      contentPadding: EdgeInsets.zero,
                      leading: _icon(s.state),
                      title: Text(s.title),
                      subtitle: s.state == StepState.failed
                          ? Text(s.error ?? 'Error', style: const TextStyle(color: OmniColors.rose))
                          : s.state == StepState.skipped
                              ? const Text('No incluido en tu licencia')
                              : null,
                    ),
                  if (failedIndex >= 0) ...[
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      key: const Key('retry_button'),
                      icon: const Icon(Icons.refresh, size: 18),
                      label: const Text('Reintentar'),
                      onPressed: _running ? null : () => _runFrom(failedIndex),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
