import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:omniserv_mobile/modules/owner/app_state.dart';
import 'package:omniserv_mobile/shared/theme/omni_theme.dart';

/// Modal / Pantalla para desbloqueo rápido con PIN de cajero.
/// Se activa tras inactividad o cuando se requiere autorizar una operación sensible.
class PinUnlockScreen extends StatefulWidget {
  final VoidCallback? onSuccess;
  final bool isDismissible;

  const PinUnlockScreen({
    super.key,
    this.onSuccess,
    this.isDismissible = false,
  });

  @override
  State<PinUnlockScreen> createState() => _PinUnlockScreenState();
}

class _PinUnlockScreenState extends State<PinUnlockScreen> {
  String _enteredPin = '';
  bool _isLoading = false;
  String? _errorMessage;

  static const int _pinLength = 4;

  void _onDigitPress(String digit) {
    if (_enteredPin.length < _pinLength) {
      setState(() {
        _errorMessage = null;
        _enteredPin += digit;
      });

      if (_enteredPin.length == _pinLength) {
        _verifyPin();
      }
    }
  }

  void _onDelete() {
    if (_enteredPin.isNotEmpty) {
      setState(() {
        _errorMessage = null;
        _enteredPin = _enteredPin.substring(0, _enteredPin.length - 1);
      });
    }
  }

  Future<void> _verifyPin() async {
    setState(() => _isLoading = true);
    
    // Simulación / Verificación de PIN cajero con backend o app state
    final appState = context.read<AppState>();
    
    try {
      // Intentar validación de PIN
      final ok = await appState.verifyPin(_enteredPin);
      if (!mounted) return;

      if (ok) {
        if (widget.onSuccess != null) {
          widget.onSuccess!();
        } else {
          Navigator.of(context).pop(true);
        }
      } else {
        setState(() {
          _errorMessage = 'PIN incorrecto. Inténtelo de nuevo.';
          _enteredPin = '';
          _isLoading = false;
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Error validando PIN';
        _enteredPin = '';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final userName = state.user?.name ?? 'Cajero';

    return PopScope(
      canPop: widget.isDismissible,
      child: Scaffold(
        backgroundColor: OmniColors.canvas,
        appBar: widget.isDismissible
            ? AppBar(
                backgroundColor: Colors.transparent,
                elevation: 0,
                leading: IconButton(
                  icon: const Icon(Icons.close, color: OmniColors.primary),
                  onPressed: () => Navigator.of(context).pop(false),
                ),
              )
            : null,
        body: SafeArea(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Spacer(),
              // Icono y título
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: OmniColors.primary.withValues(alpha: 0.08),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.lock_outline,
                  size: 32,
                  color: OmniColors.primary,
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'Sesión bloqueada',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: OmniColors.primary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Hola $userName, ingresa tu PIN de 4 dígitos',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 14,
                  color: OmniColors.secondary,
                ),
              ),
              const SizedBox(height: 32),

              // PIN Indicators (Dots)
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(_pinLength, (index) {
                  final isFilled = index < _enteredPin.length;
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    margin: const EdgeInsets.symmetric(horizontal: 10),
                    width: 16,
                    height: 16,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isFilled ? OmniColors.primary : Colors.transparent,
                      border: Border.all(
                        color: isFilled ? OmniColors.primary : OmniColors.dividerStrong,
                        width: 2,
                      ),
                    ),
                  );
                }),
              ),
              const SizedBox(height: 16),

              // Mensaje de error
              if (_errorMessage != null)
                Text(
                  _errorMessage!,
                  style: GoogleFonts.plusJakartaSans(
                    color: Colors.red.shade600,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                )
              else if (_isLoading)
                const SizedBox(
                  height: 18,
                  width: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              else
                const SizedBox(height: 18),

              const Spacer(),

              // Teclado numérico
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 40),
                child: Column(
                  children: [
                    _buildKeypadRow(['1', '2', '3']),
                    const SizedBox(height: 16),
                    _buildKeypadRow(['4', '5', '6']),
                    const SizedBox(height: 16),
                    _buildKeypadRow(['7', '8', '9']),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        const SizedBox(width: 72, height: 72),
                        _buildDigitButton('0'),
                        _buildActionButton(
                          icon: Icons.backspace_outlined,
                          onPressed: _onDelete,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const Spacer(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildKeypadRow(List<String> digits) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: digits.map((d) => _buildDigitButton(d)).toList(),
    );
  }

  Widget _buildDigitButton(String digit) {
    return SizedBox(
      width: 72,
      height: 72,
      child: Material(
        color: OmniColors.paper,
        shape: const CircleBorder(),
        elevation: 0,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: _isLoading ? null : () => _onDigitPress(digit),
          child: Center(
            child: Text(
              digit,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 24,
                fontWeight: FontWeight.w600,
                color: OmniColors.primary,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required VoidCallback onPressed,
  }) {
    return SizedBox(
      width: 72,
      height: 72,
      child: Material(
        color: Colors.transparent,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: _isLoading ? null : onPressed,
          child: Center(
            child: Icon(
              icon,
              size: 24,
              color: OmniColors.primary,
            ),
          ),
        ),
      ),
    );
  }
}
