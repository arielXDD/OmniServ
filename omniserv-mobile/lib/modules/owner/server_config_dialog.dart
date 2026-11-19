import 'package:flutter/material.dart';
import 'package:omniserv_mobile/core/net/api_client.dart';
import 'package:omniserv_mobile/shared/theme/omni_theme.dart';

/// Diálogo para indicar la dirección del servidor de OmniServ.
/// Devuelve true si se guardó una dirección nueva.
/// (En F2.3 la URL pasará a ser fija por *flavor* en los builds de release.)
Future<bool> showServerConfigDialog(BuildContext context) async {
  final saved = await showDialog<bool>(context: context, builder: (_) => const _ServerConfigDialog());
  return saved ?? false;
}

/// El diálogo es dueño de su controlador: liberarlo justo al cerrar (antes de que termine
/// la animación de salida, con el teclado abierto) rompía el árbol de widgets.
class _ServerConfigDialog extends StatefulWidget {
  const _ServerConfigDialog();

  @override
  State<_ServerConfigDialog> createState() => _ServerConfigDialogState();
}

class _ServerConfigDialogState extends State<_ServerConfigDialog> {
  late final _ctrl = TextEditingController(text: api.baseUrl.replaceAll('/api/v1', ''));

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Configurar servidor'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Dirección IP o dominio del servidor de OmniServ:',
            style: TextStyle(fontSize: 13, color: OmniColors.muted),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _ctrl,
            decoration: const InputDecoration(
              labelText: 'URL del servidor',
              hintText: 'https://api.tunegocio.com',
            ),
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancelar')),
        FilledButton(
          onPressed: () async {
            await api.setBaseUrl(_ctrl.text.trim());
            if (context.mounted) Navigator.pop(context, true);
          },
          child: const Text('Guardar'),
        ),
      ],
    );
  }
}
