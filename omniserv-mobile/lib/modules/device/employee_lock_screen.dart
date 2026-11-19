import 'dart:async';

import 'package:flutter/material.dart';

import 'package:omniserv_mobile/core/auth/employee_session.dart';
import 'package:omniserv_mobile/core/db/local_db.dart';
import 'package:omniserv_mobile/shared/theme/omni_theme.dart';

const roleNames = {
  'owner': 'Dueño',
  'admin': 'Administrador',
  'cajero': 'Cajero',
  'tecnico': 'Técnico',
  'solo_agenda': 'Agenda',
};

/// "¿Quién usa el teléfono?" (M2.4): el empleado elige su nombre y escribe su PIN.
/// El PIN se verifica sin red contra el hash descargado; tras varios fallos se bloquea.
class EmployeeLockScreen extends StatefulWidget {
  const EmployeeLockScreen({
    super.key,
    required this.session,
    required this.tenantName,
    this.onSync,
    this.onOwnerLogin,
    this.onUnlink,
  });

  final EmployeeSession session;
  final String tenantName;

  /// Sincronizar para traer empleados nuevos o PINs cambiados.
  final Future<void> Function()? onSync;

  /// "Entrar con correo (dueño)": abre el login de la cuenta del dueño.
  final VoidCallback? onOwnerLogin;

  /// "Desvincular este teléfono" (pide el PIN de un dueño o administrador).
  final VoidCallback? onUnlink;

  @override
  State<EmployeeLockScreen> createState() => _EmployeeLockScreenState();
}

class _EmployeeLockScreenState extends State<EmployeeLockScreen> {
  List<Employee>? _employees;
  Employee? _selected;
  String _pin = '';
  String? _error;
  bool _checking = false;
  bool _syncing = false;
  DateTime? _lockedUntil;
  Timer? _tick;

  static const _minPin = 4, _maxPin = 8;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  /// Cuenta regresiva del bloqueo por intentos; se borra sola al terminar.
  void _startLock(DateTime? until) {
    _tick?.cancel();
    _lockedUntil = until;
    if (until == null) return;
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() {
        if (!DateTime.now().isBefore(_lockedUntil!)) {
          _tick?.cancel();
          _lockedUntil = null;
          _error = null;
        }
      });
    });
  }

  String _countdown() {
    final left = _lockedUntil!.difference(DateTime.now());
    final secs = left.inSeconds < 0 ? 0 : left.inSeconds + 1;
    return '${secs ~/ 60}:${(secs % 60).toString().padLeft(2, '0')}';
  }

  Future<void> _select(Employee e) async {
    setState(() {
      _selected = e;
      _pin = '';
      _error = null;
    });
    final until = await widget.session.lockedUntil(e.id);
    if (mounted) setState(() => _startLock(until));
  }

  Future<void> _load() async {
    final list = await widget.session.db.employeesWithPin();
    if (!mounted) return;
    setState(() {
      _employees = list;
      if (list.length == 1) _selected = list.first;
    });
  }

  Future<void> _sync() async {
    if (widget.onSync == null) return;
    setState(() => _syncing = true);
    try {
      await widget.onSync!();
    } finally {
      if (mounted) setState(() => _syncing = false);
    }
    await _load();
  }

  void _digit(String d) {
    if (_checking || _lockedUntil != null || _pin.length >= _maxPin) return;
    setState(() {
      _pin += d;
      _error = null;
    });
  }

  void _back() {
    if (_pin.isEmpty || _checking) return;
    setState(() => _pin = _pin.substring(0, _pin.length - 1));
  }

  Future<void> _submit() async {
    final emp = _selected;
    if (emp == null || _pin.length < _minPin || _checking) return;
    setState(() => _checking = true);
    final r = await widget.session.unlock(emp.id, _pin);
    if (!mounted) return;
    setState(() {
      _checking = false;
      _pin = '';
      _error = switch (r.result) {
        PinResult.ok => null,
        PinResult.wrong => 'PIN incorrecto. Te quedan ${r.remaining} intentos.',
        PinResult.locked => null,
        PinResult.unknownEmployee => 'Este empleado ya no puede usar el teléfono. Sincroniza.',
      };
      if (r.result == PinResult.locked) _startLock(r.lockedUntil);
    });
  }

  Widget _key(String label, {VoidCallback? onTap, Widget? child, Key? key}) => Expanded(
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: SizedBox(
            height: 56,
            child: OutlinedButton(
              key: key,
              onPressed: onTap,
              style: OutlinedButton.styleFrom(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
              ),
              child: child ?? Text(label, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w600)),
            ),
          ),
        ),
      );

  Widget _pad() => Column(
        children: [
          for (final row in const [
            ['1', '2', '3'],
            ['4', '5', '6'],
            ['7', '8', '9'],
          ])
            Row(children: [for (final d in row) _key(d, onTap: () => _digit(d), key: Key('pin_$d'))]),
          Row(children: [
            _key('', onTap: _back, child: const Icon(Icons.backspace_outlined), key: const Key('pin_back')),
            _key('0', onTap: () => _digit('0'), key: const Key('pin_0')),
            _key('',
                key: const Key('pin_enter'),
                onTap: _pin.length >= _minPin && !_checking ? _submit : null,
                child: _checking
                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.check)),
          ]),
        ],
      );

  @override
  Widget build(BuildContext context) {
    final list = _employees;
    return Scaffold(
      backgroundColor: OmniColors.canvas,
      appBar: AppBar(
        title: Text(widget.tenantName),
        automaticallyImplyLeading: false,
        actions: [
          if (widget.onSync != null)
            IconButton(
              tooltip: 'Sincronizar',
              onPressed: _syncing ? null : _sync,
              icon: _syncing
                  ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.sync),
            ),
          if (widget.onOwnerLogin != null || widget.onUnlink != null)
            PopupMenuButton<String>(
              key: const Key('lock_menu'),
              tooltip: 'Más opciones',
              onSelected: (v) {
                if (v == 'login') widget.onOwnerLogin?.call();
                if (v == 'unlink') widget.onUnlink?.call();
              },
              itemBuilder: (_) => [
                if (widget.onOwnerLogin != null)
                  const PopupMenuItem(
                    value: 'login',
                    child: ListTile(leading: Icon(Icons.login), title: Text('Entrar con correo (dueño)')),
                  ),
                if (widget.onUnlink != null)
                  const PopupMenuItem(
                    value: 'unlink',
                    child: ListTile(leading: Icon(Icons.phonelink_erase_outlined), title: Text('Desvincular este teléfono')),
                  ),
              ],
            ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: list == null
                ? const CircularProgressIndicator()
                : list.isEmpty
                    ? Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(
                          'Ningún empleado tiene PIN para este teléfono.\n\n'
                          'El dueño debe asignarlo en el panel web (Configuración → Usuarios → PIN de la app) '
                          'y después sincronizar aquí.',
                          key: const Key('no_employees'),
                          textAlign: TextAlign.center,
                        ),
                      )
                    : ListView(
                        padding: const EdgeInsets.all(20),
                        children: [
                          Text(_selected == null ? '¿Quién usa el teléfono?' : 'Hola, ${_selected!.fullName}',
                              style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
                          const SizedBox(height: 12),
                          if (_selected == null)
                            for (final e in list)
                              Card(
                                child: ListTile(
                                  key: Key('employee_${e.id}'),
                                  leading: const Icon(Icons.person_outline),
                                  title: Text(e.fullName),
                                  subtitle: Text(roleNames[e.role] ?? e.role),
                                  onTap: () => _select(e),
                                ),
                              )
                          else ...[
                            if (list.length > 1)
                              Align(
                                alignment: Alignment.centerLeft,
                                child: TextButton.icon(
                                  onPressed: () => setState(() {
                                    _selected = null;
                                    _pin = '';
                                    _error = null;
                                    _startLock(null);
                                  }),
                                  icon: const Icon(Icons.arrow_back, size: 18),
                                  label: const Text('No soy yo'),
                                ),
                              ),
                            const SizedBox(height: 8),
                            Center(
                              child: Text(
                                _pin.isEmpty ? 'Escribe tu PIN' : '•' * _pin.length,
                                key: const Key('pin_display'),
                                style: const TextStyle(fontSize: 28, letterSpacing: 8),
                              ),
                            ),
                            if (_lockedUntil != null)
                              Padding(
                                padding: const EdgeInsets.only(top: 8),
                                child: Text('Demasiados intentos. Intenta de nuevo en ${_countdown()}',
                                    key: const Key('pin_locked'),
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(color: OmniColors.rose, fontWeight: FontWeight.w600)),
                              )
                            else if (_error != null)
                              Padding(
                                padding: const EdgeInsets.only(top: 8),
                                child: Text(_error!,
                                    key: const Key('pin_error'),
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(color: OmniColors.rose, fontWeight: FontWeight.w600)),
                              ),
                            const SizedBox(height: 16),
                            _pad(),
                          ],
                        ],
                      ),
          ),
        ),
      ),
    );
  }
}
