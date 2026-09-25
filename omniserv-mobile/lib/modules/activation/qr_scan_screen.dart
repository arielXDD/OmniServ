import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import 'package:omniserv_mobile/modules/activation/activation_code.dart';

/// Escanea el QR del código de activación y devuelve el texto leído (M1.5).
/// Solo acepta lecturas que contengan un código OMNI válido.
class QrScanScreen extends StatefulWidget {
  const QrScanScreen({
    super.key,
    this.title = 'Escanear código',
    this.formats = const [BarcodeFormat.qrCode],
    this.accept,
  });

  final String title;

  /// Formatos que se buscan (por defecto solo QR, para la activación).
  final List<BarcodeFormat> formats;

  /// Qué lecturas se aceptan; por defecto, un código de activación válido.
  final bool Function(String raw)? accept;

  @override
  State<QrScanScreen> createState() => _QrScanScreenState();
}

class _QrScanScreenState extends State<QrScanScreen> {
  late final _controller = MobileScannerController(
    formats: widget.formats,
    detectionSpeed: DetectionSpeed.noDuplicates,
  );
  bool _done = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    if (_done) return;
    for (final b in capture.barcodes) {
      final raw = b.rawValue;
      if (raw != null && (widget.accept?.call(raw) ?? codeFromScan(raw) != null)) {
        _done = true;
        Navigator.of(context).pop(raw);
        return;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: Stack(
        children: [
          MobileScanner(
            controller: _controller,
            onDetect: _onDetect,
            errorBuilder: (context, error) => Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'No se pudo usar la cámara (${error.errorCode.name}). '
                  'Revisa el permiso de cámara o escribe el código a mano.',
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ),
          const Align(
            alignment: Alignment.bottomCenter,
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'Apunta al QR que muestra el panel web',
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
