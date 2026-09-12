import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/omni_theme.dart';
import 'shell_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final email = TextEditingController(text: 'admin@demo.com');
  final password = TextEditingController(text: 'OmniServ2026!');

  @override
  void dispose() {
    email.dispose();
    password.dispose();
    super.dispose();
  }

  void _enter() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const ShellScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: OmniColors.canvas,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: Colors.white,
                  border: Border.all(color: OmniColors.dividerStrong),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(28),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 32,
                            height: 32,
                            decoration: BoxDecoration(
                              color: OmniColors.ink,
                              borderRadius: BorderRadius.circular(2),
                            ),
                            child: const Icon(Icons.auto_awesome, color: Colors.white, size: 16),
                          ),
                          const SizedBox(width: 10),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('OmniServ', style: GoogleFonts.plusJakartaSans(fontSize: 18, fontWeight: FontWeight.w800)),
                              Text('Tu negocio, en todas partes', style: GoogleFonts.plusJakartaSans(fontSize: 11, color: OmniColors.muted)),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 22),
                      const Text('Correo', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: OmniColors.secondary)),
                      const SizedBox(height: 6),
                      TextField(controller: email, keyboardType: TextInputType.emailAddress),
                      const SizedBox(height: 12),
                      const Text('Contraseña', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: OmniColors.secondary)),
                      const SizedBox(height: 6),
                      TextField(controller: password, obscureText: true),
                      const SizedBox(height: 16),
                      FilledButton(onPressed: _enter, child: const Text('Iniciar sesión')),
                      const SizedBox(height: 8),
                      Text(
                        'Cascarón visual. El contrato /api/v1 se cablea en el siguiente corte.',
                        style: GoogleFonts.plusJakartaSans(fontSize: 11, color: OmniColors.muted),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
