import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:omniserv_mobile/core/net/api_client.dart';
import 'package:omniserv_mobile/shared/theme/omni_theme.dart';

/// Datos para cobrar por transferencia: CLABE y titular, mostrados como QR de texto plano.
/// Se configuran una vez (panel web o aquí, como dueño) y los ve cualquier app del negocio.
class PaymentInfo {
  const PaymentInfo(this.clabe, this.name);
  final String clabe;
  final String name;

  bool get isEmpty => clabe.isEmpty;

  /// Texto que lleva el QR (solo texto: cualquier lector de QR lo muestra).
  String get qrText => 'CLABE: $clabe\nTitular: $name';

  static const _kClabe = 'payment_clabe';
  static const _kName = 'payment_name';

  /// Lee del servidor y guarda una copia para usarla sin conexión.
  static Future<PaymentInfo> load() async {
    final prefs = await SharedPreferences.getInstance();
    try {
      final data = await api.get(api.device != null && !api.hasToken ? '/device/payment' : '/tenant');
      final info = PaymentInfo('${data['payment_clabe'] ?? ''}', '${data['payment_name'] ?? ''}');
      await prefs.setString(_kClabe, info.clabe);
      await prefs.setString(_kName, info.name);
      return info;
    } catch (_) {
      return PaymentInfo(prefs.getString(_kClabe) ?? '', prefs.getString(_kName) ?? '');
    }
  }

  /// Solo dueño/admin: guarda en el servidor (el servidor valida el dígito verificador).
  static Future<PaymentInfo> save(String clabe, String name) async {
    final data = await api.patch('/tenant', {'payment_clabe': clabe, 'payment_name': name});
    final info = PaymentInfo('${data['payment_clabe'] ?? ''}', '${data['payment_name'] ?? ''}');
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kClabe, info.clabe);
    await prefs.setString(_kName, info.name);
    return info;
  }
}

/// El QR con la CLABE y el titular, más un botón para copiar la CLABE.
class TransferQrCard extends StatelessWidget {
  const TransferQrCard({super.key, required this.info, this.size = 220});
  final PaymentInfo info;
  final double size;

  @override
  Widget build(BuildContext context) {
    if (info.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(16),
        child: Text(
          'Aún no hay CLABE registrada. El dueño la agrega en Más → Cobro por transferencia (QR) o en el panel web.',
          textAlign: TextAlign.center,
          style: TextStyle(color: OmniColors.secondary),
        ),
      );
    }
    final spaced = info.clabe.replaceAllMapped(
      RegExp(r'^(\d{3})(\d{3})(\d{11})(\d)$'),
      (m) => '${m[1]} ${m[2]} ${m[3]} ${m[4]}',
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(color: OmniColors.divider),
            borderRadius: BorderRadius.circular(8),
          ),
          child: QrImageView(
            data: info.qrText,
            size: size,
            semanticsLabel: 'Código QR con la CLABE ${info.clabe} a nombre de ${info.name}',
          ),
        ),
        const SizedBox(height: 12),
        Text('CLABE', style: GoogleFonts.plusJakartaSans(fontSize: 12, color: OmniColors.secondary)),
        SelectableText(spaced, style: GoogleFonts.jetBrainsMono(fontSize: 17, fontWeight: FontWeight.w700)),
        const SizedBox(height: 6),
        Text('Titular', style: GoogleFonts.plusJakartaSans(fontSize: 12, color: OmniColors.secondary)),
        Text(info.name.isEmpty ? '—' : info.name,
            textAlign: TextAlign.center,
            style: GoogleFonts.plusJakartaSans(fontSize: 15, fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        TextButton.icon(
          icon: const Icon(Icons.copy, size: 16),
          label: const Text('Copiar CLABE'),
          onPressed: () async {
            await Clipboard.setData(ClipboardData(text: info.clabe));
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('CLABE copiada')));
            }
          },
        ),
      ],
    );
  }
}

/// Al cobrar con transferencia: muestra el QR y el total. Devuelve true si la persona
/// confirma que ya recibió el depósito.
Future<bool> showTransferQrSheet(BuildContext context, {required String total}) async {
  final ok = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 16),
        child: FutureBuilder<PaymentInfo>(
          future: PaymentInfo.load(),
          builder: (ctx, snap) => Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Cobro por transferencia', style: GoogleFonts.plusJakartaSans(fontSize: 18, fontWeight: FontWeight.w800)),
              Text(total, style: GoogleFonts.plusJakartaSans(fontSize: 30, fontWeight: FontWeight.w800, color: OmniColors.xfer)),
              const SizedBox(height: 4),
              const Text('Pide al cliente que escanee el código o copie la CLABE.',
                  textAlign: TextAlign.center, style: TextStyle(color: OmniColors.secondary)),
              const SizedBox(height: 12),
              if (!snap.hasData)
                const Padding(padding: EdgeInsets.all(40), child: CircularProgressIndicator())
              else
                TransferQrCard(info: snap.data!, size: 200),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(ctx, false),
                      style: OutlinedButton.styleFrom(minimumSize: const Size(0, 52)),
                      child: const Text('Cancelar'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton(
                      onPressed: () => Navigator.pop(ctx, true),
                      style: FilledButton.styleFrom(backgroundColor: OmniColors.xfer, minimumSize: const Size(0, 52)),
                      child: const Text('Ya la recibí'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    ),
  );
  return ok ?? false;
}

/// Pantalla "Cobro por transferencia (QR)". El dueño puede editar la CLABE; el empleado solo la ve.
class TransferQrScreen extends StatefulWidget {
  const TransferQrScreen({super.key, this.editable = false});
  final bool editable;

  @override
  State<TransferQrScreen> createState() => _TransferQrScreenState();
}

class _TransferQrScreenState extends State<TransferQrScreen> {
  PaymentInfo? _info;
  final _clabe = TextEditingController();
  final _name = TextEditingController();
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    PaymentInfo.load().then((i) {
      if (!mounted) return;
      setState(() => _info = i);
      _clabe.text = i.clabe;
      _name.text = i.name;
    });
  }

  @override
  void dispose() {
    _clabe.dispose();
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final clabe = _clabe.text.replaceAll(RegExp(r'\s'), '');
    if (clabe.isNotEmpty && !RegExp(r'^\d{18}$').hasMatch(clabe)) {
      setState(() => _error = 'La CLABE lleva exactamente 18 números.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final info = await PaymentInfo.save(clabe, _name.text.trim());
      if (!mounted) return;
      setState(() => _info = info);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Datos guardados')));
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } catch (_) {
      setState(() => _error = 'No se pudo guardar. Revisa la conexión.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final info = _info;
    return Scaffold(
      backgroundColor: OmniColors.canvas,
      appBar: AppBar(title: const Text('Cobro por transferencia')),
      body: info == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(20),
              children: [
                const Text(
                  'Muestra este código al cliente: al escanearlo verá la CLABE y el nombre del titular para hacer la transferencia.',
                  style: TextStyle(color: OmniColors.secondary),
                ),
                const SizedBox(height: 16),
                Center(child: TransferQrCard(info: info)),
                if (widget.editable) ...[
                  const SizedBox(height: 24),
                  Text('Cambiar datos', style: GoogleFonts.plusJakartaSans(fontSize: 16, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _clabe,
                    keyboardType: TextInputType.number,
                    maxLength: 18,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: const InputDecoration(labelText: 'CLABE interbancaria (18 números)'),
                  ),
                  TextField(
                    controller: _name,
                    maxLength: 80,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(labelText: 'Nombre del titular de la cuenta'),
                  ),
                  if (_error != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text(_error!, style: const TextStyle(color: OmniColors.rose)),
                    ),
                  FilledButton(
                    onPressed: _saving ? null : _save,
                    style: FilledButton.styleFrom(minimumSize: const Size(0, 52)),
                    child: Text(_saving ? 'Guardando…' : 'Guardar'),
                  ),
                ],
              ],
            ),
    );
  }
}
