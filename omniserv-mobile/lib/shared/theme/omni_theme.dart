import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Tokens alineados con omniserv-web (`src/lib/app.css`).
class OmniColors {
  static const canvas = Color(0xFFFAF9F6);
  static const paper = Color(0xFFF4F1EA);
  static const ticket = Color(0xFFFFFDF7);
  static const ink = Color(0xFF0F172A);
  static const primary = ink;
  static const inkHover = Color(0xFF1E293B);
  static const secondary = Color(0xFF475569);
  static const muted = Color(0xFF94A3B8);
  static const divider = Color(0xFFB8C2D0);
  static const dividerStrong = Color(0xFF8B97A8);
  static const rose = Color(0xFF9F1239);
  static const roseBg = Color(0xFFFFF1F2);
  static const roseBorder = Color(0xFFFECDD3);
  static const warnBg = Color(0xFFFFFBEB);
  static const warnInk = Color(0xFF92400E);
  static const warnBorder = Color(0xFFFDE68A);
  static const cash = Color(0xFF047857);
  static const card = Color(0xFF0F172A);
  static const xfer = Color(0xFF5B21B6);
}

class OmniTheme {
  /// [haptics]: vibración o sonido corto al tocar botones y opciones (preferencia del teléfono).
  static ThemeData light({bool haptics = true}) {
    final sans = GoogleFonts.plusJakartaSansTextTheme();
    final mono = GoogleFonts.jetBrainsMono();
    return ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: OmniColors.canvas,
      colorScheme: const ColorScheme.light(
        primary: OmniColors.ink,
        onPrimary: Colors.white,
        surface: OmniColors.canvas,
        onSurface: OmniColors.ink,
        outline: OmniColors.divider,
      ),
      textTheme: sans.apply(
        bodyColor: OmniColors.ink,
        displayColor: OmniColors.ink,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: OmniColors.canvas,
        foregroundColor: OmniColors.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleTextStyle: GoogleFonts.plusJakartaSans(
          fontWeight: FontWeight.w800,
          fontSize: 18,
          color: OmniColors.ink,
        ),
      ),
      dividerColor: OmniColors.divider,
      dividerTheme: const DividerThemeData(
        color: OmniColors.divider,
        thickness: 1,
        space: 1,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(4),
          borderSide: const BorderSide(color: OmniColors.dividerStrong),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(4),
          borderSide: const BorderSide(color: OmniColors.dividerStrong),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(4),
          borderSide: const BorderSide(color: OmniColors.ink, width: 1.5),
        ),
        labelStyle: GoogleFonts.plusJakartaSans(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: OmniColors.secondary,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          enableFeedback: haptics,
          backgroundColor: OmniColors.ink,
          foregroundColor: Colors.white,
          elevation: 1,
          minimumSize: const Size(0, 48),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
          textStyle: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w800, fontSize: 14),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          enableFeedback: haptics,
          foregroundColor: OmniColors.secondary,
          side: const BorderSide(color: OmniColors.dividerStrong),
          minimumSize: const Size(0, 44),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
          textStyle: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600, fontSize: 13),
        ),
      ),
      textButtonTheme: TextButtonThemeData(style: TextButton.styleFrom(enableFeedback: haptics)),
      iconButtonTheme: IconButtonThemeData(style: IconButton.styleFrom(enableFeedback: haptics)),
      listTileTheme: ListTileThemeData(enableFeedback: haptics),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: Colors.white,
        indicatorColor: OmniColors.ink,
        elevation: 0,
        height: 68,
        labelTextStyle: WidgetStateProperty.resolveWith((s) {
          final selected = s.contains(WidgetState.selected);
          return GoogleFonts.plusJakartaSans(
            fontSize: 11,
            fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
            color: selected ? OmniColors.ink : OmniColors.secondary,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((s) {
          final selected = s.contains(WidgetState.selected);
          return IconThemeData(
            color: selected ? Colors.white : OmniColors.secondary,
            size: 22,
          );
        }),
      ),
      extensions: [OmniTokens(mono: mono)],
    );
  }
}

class OmniTokens extends ThemeExtension<OmniTokens> {
  const OmniTokens({required this.mono});
  final TextStyle mono;

  @override
  OmniTokens copyWith({TextStyle? mono}) => OmniTokens(mono: mono ?? this.mono);

  @override
  OmniTokens lerp(ThemeExtension<OmniTokens>? other, double t) => this;
}
