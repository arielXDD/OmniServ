import 'package:flutter/material.dart';
import 'screens/login_screen.dart';
import 'theme/omni_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const OmniServApp());
}

class OmniServApp extends StatelessWidget {
  const OmniServApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'OmniServ',
      debugShowCheckedModeBanner: false,
      theme: OmniTheme.light(),
      home: const LoginScreen(),
    );
  }
}
