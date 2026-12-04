import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:omniserv_mobile/core/net/api_client.dart';
import 'package:omniserv_mobile/shared/theme/omni_theme.dart';

/// Una cuenta para cobrar por transferencia: CLABE y titular (opcional), mostrados como QR
/// de texto plano. El negocio puede tener varias; se configuran una vez (panel web o aquí,
/// como dueño) y las ve cualquier app del negocio.
class PaymentInfo {
  const PaymentInfo(this.clabe, this.name);
  final String clabe;
  final String name;

  bool get isEmpty => clabe.isEmpty;

  /// Texto que lleva el QR (solo texto: cualquier lector de QR lo muestra).
  String get qrText => name.trim().isEmpty ? 'CLABE: $clabe' : 'CLABE: $clabe\nTitular: ${name.trim()}';

  factory PaymentInfo.fromJson(Map<String, dynamic> j) => PaymentInfo('${j['clabe'] ?? ''}', '${j['name'] ?? ''}');
  Map<String, dynamic> toJson() => {'clabe': clabe, 'name': name};

  static const _kCache = 'payment_accounts_v1';

  static Future<List<PaymentInfo>> _store(dynamic data) async {
    final list = ((data['payment_accounts'] as List?) ?? const [])
        .map((e) => PaymentInfo.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kCache, jsonEncode(list.map((a) => a.toJson()).toList()));
    return list;
  }

  /// Lee las cuentas del servidor y guarda una copia para usarlas sin conexión.
  static Future<List<PaymentInfo>> load() async {
    try {
      return await _store(await api.get(api.device != null && !api.hasToken ? '/device/payment' : '/tenant'));
    } catch (_) {
      final raw = (await SharedPreferences.getInstance()).getString(_kCache);
      if (raw == null) return const [];
      return (jsonDecode(raw) as List).map((e) => PaymentInfo.fromJson(e as Map<String, dynamic>)).toList();
    }
  }

  /// Solo dueño/admin: guarda todas las cuentas en el servidor.
  static Future<List<PaymentInfo>> save(List<PaymentInfo> accounts) async =>
      _store(await api.patch('/tenant', {'payment_accounts': accounts.map((a) => a.toJson()).toList()}));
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
          'Aún no hay cuentas registradas. El dueño las agrega en Más → Cobro por transferencia (QR) o en el panel web.',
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
            semanticsLabel: 'Código QR con la CLABE ${info.clabe}',
          ),
        ),
        const SizedBox(height: 12),
        Text('CLABE', style: GoogleFonts.plusJakartaSans(fontSize: 12, color: OmniColors.secondary)),
        SelectableText(spaced, style: GoogleFonts.jetBrainsMono(fontSize: 17, fontWeight: FontWeight.w700)),
        const SizedBox(height: 6),
        if (info.name.trim().isNotEmpty) ...[
          Text('Titular', style: GoogleFonts.plusJakartaSans(fontSize: 12, color: OmniColors.secondary)),
          Text(info.name, textAlign: TextAlign.center, style: GoogleFonts.plusJakartaSans(fontSize: 15, fontWeight: FontWeight.w700)),
        ],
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

/// Al cobrar con transferencia: muestra el QR (y la cuenta a elegir si hay varias) y el total.
/// Devuelve true si la persona confirma que ya recibió el depósito.
Future<bool> showTransferQrSheet(BuildContext context, {required String total}) async {
  final accounts = PaymentInfo.load();
  var selected = 0;
  final ok = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    builder: (ctx) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 16),
        child: FutureBuilder<List<PaymentInfo>>(
          future: accounts,
          builder: (ctx, snap) => StatefulBuilder(
            builder: (ctx, setSheet) {
              final list = snap.data ?? const <PaymentInfo>[];
              return Column(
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
                  else ...[
                    if (list.length > 1)
                      Wrap(
                        spacing: 6,
                        alignment: WrapAlignment.center,
                        children: [
                          for (var i = 0; i < list.length; i++)
                            ChoiceChip(
                              label: Text(_accountLabel(list[i])),
                              selected: i == selected,
                              onSelected: (_) => setSheet(() => selected = i),
                            ),
                        ],
                      ),
                    const SizedBox(height: 8),
                    TransferQrCard(info: list.isEmpty ? const PaymentInfo('', '') : list[selected], size: 200),
                  ],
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
              );
            },
          ),
        ),
      ),
    ),
  );
  return ok ?? false;
}

String _accountLabel(PaymentInfo a) =>
    '${a.name.trim().isEmpty ? 'Cuenta' : a.name.trim()} ···${a.clabe.length >= 4 ? a.clabe.substring(a.clabe.length - 4) : a.clabe}';

/// Pantalla "Cobro por transferencia (QR)". El dueño puede agregar, editar y quitar cuentas;
/// el empleado solo las ve.
class TransferQrScreen extends StatefulWidget {
  const TransferQrScreen({super.key, this.editable = false});
  final bool editable;

  @override
  State<TransferQrScreen> createState() => _TransferQrScreenState();
}

class _Row {
  _Row(PaymentInfo a)
      : clabe = TextEditingController(text: a.clabe),
        name = TextEditingController(text: a.name);
  final TextEditingController clabe, name;
  PaymentInfo get value => PaymentInfo(clabe.text.replaceAll(RegExp(r'\s'), ''), name.text.trim());
  void dispose() {
    clabe.dispose();
    name.dispose();
  }
}

class _TransferQrScreenState extends State<TransferQrScreen> {
  List<_Row>? _rows;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    PaymentInfo.load().then((list) {
      if (mounted) setState(() => _rows = list.map(_Row.new).toList());
    });
  }

  @override
  void dispose() {
    for (final r in _rows ?? const <_Row>[]) {
      r.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    final accounts = _rows!.map((r) => r.value).where((a) => a.clabe.isNotEmpty || a.name.isNotEmpty).toList();
    for (var i = 0; i < accounts.length; i++) {
      if (!RegExp(r'^\d{18}$').hasMatch(accounts[i].clabe)) {
        setState(() => _error = 'Cuenta ${i + 1}: la CLABE lleva exactamente 18 números.');
        return;
      }
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final saved = await PaymentInfo.save(accounts);
      if (!mounted) return;
      for (final r in _rows!) {
        r.dispose();
      }
      setState(() => _rows = saved.map(_Row.new).toList());
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Cuentas guardadas')));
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
    final rows = _rows;
    return Scaffold(
      backgroundColor: OmniColors.canvas,
      appBar: AppBar(title: const Text('Cobro por transferencia')),
      body: rows == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(20),
              children: [
                const Text(
                  'Muestra el código al cliente: al escanearlo verá la CLABE (y el titular, si lo agregas) para hacer la transferencia.',
                  style: TextStyle(color: OmniColors.secondary),
                ),
                const SizedBox(height: 16),
                if (rows.isEmpty) const TransferQrCard(info: PaymentInfo('', '')),
                for (var i = 0; i < rows.length; i++)
                  Card(
                    margin: const EdgeInsets.only(bottom: 16),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          Text('Cuenta ${i + 1}', style: GoogleFonts.plusJakartaSans(fontSize: 16, fontWeight: FontWeight.w800)),
                          const SizedBox(height: 8),
                          if (RegExp(r'^\d{18}$').hasMatch(rows[i].value.clabe))
                            TransferQrCard(info: rows[i].value, size: 180)
                          else if (!widget.editable)
                            const Text('CLABE incompleta'),
                          if (widget.editable) ...[
                            TextField(
                              controller: rows[i].clabe,
                              keyboardType: TextInputType.number,
                              maxLength: 18,
                              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                              onChanged: (_) => setState(() {}),
                              decoration: const InputDecoration(labelText: 'CLABE interbancaria (18 números)'),
                            ),
                            TextField(
                              controller: rows[i].name,
                              maxLength: 80,
                              textCapitalization: TextCapitalization.words,
                              onChanged: (_) => setState(() {}),
                              decoration: const InputDecoration(labelText: 'Nombre del titular (opcional)'),
                            ),
                            Align(
                              alignment: Alignment.centerRight,
                              child: TextButton.icon(
                                icon: const Icon(Icons.delete_outline, color: OmniColors.rose),
                                label: Text('Quitar cuenta ${i + 1}', style: const TextStyle(color: OmniColors.rose)),
                                onPressed: () => setState(() => rows.removeAt(i).dispose()),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                if (widget.editable) ...[
                  if (rows.length < 10)
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(minimumSize: const Size(0, 52)),
                      onPressed: () => setState(() => rows.add(_Row(const PaymentInfo('', '')))),
                      icon: const Icon(Icons.add),
                      label: const Text('Agregar cuenta'),
                    ),
                  const SizedBox(height: 8),
                  if (_error != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text(_error!, style: const TextStyle(color: OmniColors.rose)),
                    ),
                  FilledButton(
                    onPressed: _saving ? null : _save,
                    style: FilledButton.styleFrom(minimumSize: const Size(0, 52)),
                    child: Text(_saving ? 'Guardando…' : 'Guardar cuentas'),
                  ),
                ],
              ],
            ),
    );
  }
}
