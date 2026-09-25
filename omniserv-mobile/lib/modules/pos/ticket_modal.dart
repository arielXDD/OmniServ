import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:omniserv_mobile/modules/pos/ticket_service.dart';
import 'package:omniserv_mobile/shared/theme/omni_theme.dart';

class TicketModal extends StatelessWidget {
  const TicketModal({super.key, required this.data});
  final TicketData data;

  @override
  Widget build(BuildContext context) {
    final textTicket = TicketService.generatePlainText(data);

    return Dialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 380, maxHeight: 620),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.receipt_long, size: 20, color: OmniColors.ink),
                      const SizedBox(width: 8),
                      Text(
                        'Comprobante #${data.ticketNumber}',
                        style: GoogleFonts.plusJakartaSans(fontSize: 16, fontWeight: FontWeight.w800),
                      ),
                    ],
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, size: 20),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFBFBFA),
                    border: Border.all(color: OmniColors.dividerStrong),
                    borderRadius: BorderRadius.circular(2),
                  ),
                  child: SingleChildScrollView(
                    child: SelectableText(
                      textTicket,
                      style: GoogleFonts.jetBrainsMono(
                        fontSize: 11,
                        height: 1.45,
                        color: OmniColors.ink,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        side: const BorderSide(color: OmniColors.dividerStrong),
                      ),
                      icon: const Icon(Icons.copy, size: 16, color: OmniColors.ink),
                      label: Text('Copiar', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700, color: OmniColors.ink)),
                      onPressed: () {
                        Clipboard.setData(ClipboardData(text: textTicket));
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Ticket copiado al portapapeles'),
                            backgroundColor: OmniColors.cash,
                            duration: Duration(seconds: 2),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: OmniColors.ink,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      icon: const Icon(Icons.print, size: 16, color: Colors.white),
                      label: Text('Imprimir', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700, color: Colors.white)),
                      onPressed: () {
                        // Generar comandos ESC/POS para la impresora Bluetooth
                        final bytes = TicketService.generateEscPosBytes(data);
                        Navigator.pop(context);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Enviando ${bytes.length} bytes ESC/POS a impresora térmica...'),
                            backgroundColor: OmniColors.cash,
                            duration: const Duration(seconds: 2),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

void showTicketModal(BuildContext context, TicketData data) {
  showDialog(
    context: context,
    builder: (_) => TicketModal(data: data),
  );
}
