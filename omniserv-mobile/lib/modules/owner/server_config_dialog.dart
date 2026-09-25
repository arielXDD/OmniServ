import 'package:flutter/material.dart';
import 'package:omniserv_mobile/core/net/api_client.dart';
import 'package:omniserv_mobile/shared/theme/omni_theme.dart';

/// Diálogo para indicar la dirección del servidor de OmniServ.
/// Devuelve true si se guardó una dirección nueva.
/// (En F2.3 la URL pasará a ser fija por *flavor* en los builds de release.)
Future<bool> showServerConfigDialog(BuildContext context) async {
  final ctrl = TextEditingController(text: api.baseUrl.replaceAll('/api/v1', ''));
  final saved = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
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
            controller: ctrl,
            decoration: const InputDecoration(
              labelText: 'URL del servidor',
              hintText: 'https://api.tunegocio.com',
            ),
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
        FilledButton(
          onPressed: () async {
            await api.setBaseUrl(ctrl.text.trim());
            if (ctx.mounted) Navigator.pop(ctx, true);
          },
          child: const Text('Guardar'),
        ),
      ],
    ),
  );
  ctrl.dispose();
  return saved ?? false;
}
