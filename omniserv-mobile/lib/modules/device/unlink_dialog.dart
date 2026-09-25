import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:omniserv_mobile/core/auth/employee_session.dart';
import 'package:omniserv_mobile/core/db/local_db.dart';
import 'package:omniserv_mobile/shared/theme/omni_theme.dart';

/// Pide el PIN de un dueño o administrador para desvincular el teléfono.
/// Devuelve el id del empleado que autorizó, o null si se canceló.
Future<String?> showUnlinkAuthDialog(BuildContext context, EmployeeSession session) async {
  final admins = (await session.db.employeesWithPin()).where((e) => e.role == 'owner' || e.role == 'admin').toList();
  if (!context.mounted) return null;
  if (admins.isEmpty) {
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Desvincular este teléfono'),
        content: const Text(
          'Ningún dueño o administrador tiene PIN en este teléfono. Desvincúlalo desde el panel web '
          '(Configuración → Dispositivos) o asigna un PIN a un administrador y sincroniza.',
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Entendido'))],
      ),
    );
    return null;
  }
  return showDialog<String>(context: context, builder: (_) => _UnlinkDialog(session: session, admins: admins));
}

class _UnlinkDialog extends StatefulWidget {
  const _UnlinkDialog({required this.session, required this.admins});

  final EmployeeSession session;
  final List<Employee> admins;

  @override
  State<_UnlinkDialog> createState() => _UnlinkDialogState();
}

class _UnlinkDialogState extends State<_UnlinkDialog> {
  late Employee _who = widget.admins.first;
  final _pin = TextEditingController();
  String? _error;
  bool _checking = false;

  @override
  void dispose() {
    _pin.dispose();
    super.dispose();
  }

  Future<void> _confirm() async {
    if (_pin.text.length < 4 || _checking) return;
    setState(() {
      _checking = true;
      _error = null;
    });
    final r = await widget.session.unlock(_who.id, _pin.text, enter: false);
    if (!mounted) return;
    if (r.result == PinResult.ok) {
      Navigator.pop(context, _who.id);
      return;
    }
    setState(() {
      _checking = false;
      _pin.clear();
      _error = switch (r.result) {
        PinResult.wrong => 'PIN incorrecto. Te quedan ${r.remaining} intentos.',
        PinResult.locked => 'Demasiados intentos. Espera unos minutos.',
        _ => 'Este empleado ya no puede autorizar. Sincroniza.',
      };
    });
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('Desvincular este teléfono'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Se borrarán del teléfono todos los datos del negocio y habrá que activarlo de nuevo con un código. '
              'Lo que no se haya sincronizado se pierde.',
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<Employee>(
              initialValue: _who,
              decoration: const InputDecoration(labelText: 'Autoriza'),
              items: [
                for (final e in widget.admins) DropdownMenuItem(value: e, child: Text(e.fullName)),
              ],
              onChanged: (e) => setState(() => _who = e ?? _who),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const Key('unlink_pin'),
              controller: _pin,
              obscureText: true,
              keyboardType: TextInputType.number,
              maxLength: 8,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: InputDecoration(labelText: 'PIN', errorText: _error, counterText: ''),
              onSubmitted: (_) => _confirm(),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: _checking ? null : () => Navigator.pop(context), child: const Text('Cancelar')),
          FilledButton(
            key: const Key('unlink_confirm'),
            style: FilledButton.styleFrom(backgroundColor: OmniColors.rose),
            onPressed: _checking ? null : _confirm,
            child: _checking
                ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                : const Text('Desvincular'),
          ),
        ],
      );
}
