import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Preferencias de apariencia de este teléfono (no del negocio): letra más grande y vibración al
/// tocar. Son las mismas opciones que se prueban en el panel "App" de las plantillas web.
class Appearance extends ChangeNotifier {
  static const _kBigText = 'apariencia.letra_grande';
  static const _kHaptics = 'apariencia.vibracion';

  /// Factor de la letra grande; se suma a lo que ya pida el sistema del teléfono.
  static const bigTextFactor = 1.15;

  bool bigText = false;
  bool haptics = true;

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    bigText = p.getBool(_kBigText) ?? false;
    haptics = p.getBool(_kHaptics) ?? true;
    notifyListeners();
  }

  Future<void> setBigText(bool value) async {
    bigText = value;
    notifyListeners();
    await (await SharedPreferences.getInstance()).setBool(_kBigText, value);
  }

  Future<void> setHaptics(bool value) async {
    haptics = value;
    notifyListeners();
    if (value) HapticFeedback.selectionClick();
    await (await SharedPreferences.getInstance()).setBool(_kHaptics, value);
  }

  /// Escala de texto final: la del sistema y, si está activa, la letra grande.
  TextScaler scaler(TextScaler system) =>
      bigText ? TextScaler.linear(system.scale(1) * bigTextFactor) : system;
}

final appearance = Appearance();
