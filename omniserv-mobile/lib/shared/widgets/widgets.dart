import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:omniserv_mobile/shared/theme/omni_theme.dart';

class Kicker extends StatelessWidget {
  const Kicker(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text.toUpperCase(),
      style: GoogleFonts.plusJakartaSans(
        fontSize: 11,
        fontWeight: FontWeight.w800,
        letterSpacing: 1.4,
        color: OmniColors.muted,
      ),
    );
  }
}

class Hairline extends StatelessWidget {
  const Hairline({super.key});

  @override
  Widget build(BuildContext context) {
    return const Divider(height: 1, thickness: 1, color: OmniColors.divider);
  }
}

class StatusPill extends StatelessWidget {
  const StatusPill(this.label, {super.key, this.kind = 'neutral'});
  final String label;
  final String kind;

  @override
  Widget build(BuildContext context) {
    Color bg = const Color(0xFFF8FAFC);
    Color fg = OmniColors.secondary;
    Color bd = OmniColors.divider;
    if (kind == 'success') {
      bg = const Color(0xFFECFDF5);
      fg = const Color(0xFF047857);
      bd = const Color(0xFFA7F3D0);
    } else if (kind == 'danger') {
      bg = OmniColors.roseBg;
      fg = OmniColors.rose;
      bd = OmniColors.roseBorder;
    } else if (kind == 'warning') {
      bg = OmniColors.warnBg;
      fg = OmniColors.warnInk;
      bd = OmniColors.warnBorder;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        border: Border.all(color: bd),
        borderRadius: BorderRadius.circular(2),
      ),
      child: Text(
        label,
        style: GoogleFonts.plusJakartaSans(fontSize: 11, fontWeight: FontWeight.w800, color: fg),
      ),
    );
  }
}

class EmptyHint extends StatelessWidget {
  const EmptyHint(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 28),
      child: Text(text, style: const TextStyle(color: OmniColors.muted, fontSize: 13)),
    );
  }
}
