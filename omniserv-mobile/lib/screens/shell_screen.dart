import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/omni_theme.dart';
import 'agenda_screen.dart';
import 'cobrar_screen.dart';
import 'hoy_screen.dart';
import 'login_screen.dart';
import 'mas_screen.dart';

class ShellScreen extends StatefulWidget {
  const ShellScreen({super.key});

  @override
  State<ShellScreen> createState() => _ShellScreenState();
}

class _ShellScreenState extends State<ShellScreen> {
  int index = 2;

  static const titles = ['Cobrar', 'Agenda', 'Operación de hoy', 'Más'];

  @override
  Widget build(BuildContext context) {
    final pages = [
      const CobrarScreen(),
      const AgendaScreen(),
      HoyScreen(onCobrar: () => setState(() => index = 0)),
      MasScreen(
        onLogout: () {
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(builder: (_) => const LoginScreen()),
          );
        },
      ),
    ];

    return Scaffold(
      backgroundColor: index == 0 ? OmniColors.paper : OmniColors.canvas,
      appBar: index == 0
          ? null
          : AppBar(
              title: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(titles[index]),
                  Text(
                    'Administrador Demo · sin turno',
                    style: GoogleFonts.plusJakartaSans(fontSize: 12, color: OmniColors.secondary, fontWeight: FontWeight.w500),
                  ),
                ],
              ),
              bottom: const PreferredSize(
                preferredSize: Size.fromHeight(1),
                child: Divider(height: 1, thickness: 1, color: OmniColors.dividerStrong),
              ),
            ),
      body: pages[index],
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Divider(height: 1, thickness: 1, color: OmniColors.dividerStrong),
          NavigationBar(
            selectedIndex: index,
            onDestinationSelected: (i) => setState(() => index = i),
            destinations: const [
              NavigationDestination(icon: Icon(Icons.point_of_sale_outlined), selectedIcon: Icon(Icons.point_of_sale), label: 'Cobrar'),
              NavigationDestination(icon: Icon(Icons.calendar_today_outlined), selectedIcon: Icon(Icons.calendar_today), label: 'Agenda'),
              NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Hoy'),
              NavigationDestination(icon: Icon(Icons.more_horiz), selectedIcon: Icon(Icons.more_horiz), label: 'Más'),
            ],
          ),
        ],
      ),
    );
  }
}
