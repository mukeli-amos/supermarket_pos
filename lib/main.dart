
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'providers/app_provider.dart';
import 'screens/login_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  runApp(
    ChangeNotifierProvider(
      create: (context) => AppProvider(),
      child: const SupermarketPOS(),
    ),
  );
}

class SupermarketPOS extends StatelessWidget {
  const SupermarketPOS({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Supermarket POS',
      debugShowCheckedModeBanner: false,

     theme: ThemeData(
  useMaterial3: true,
  colorScheme: ColorScheme.fromSeed(
    seedColor: const Color(0xFF172B4D),
    primary: const Color(0xFF172B4D),
    secondary: const Color(0xFF2878D0),
    surface: Colors.white,
  ),
  scaffoldBackgroundColor: const Color(0xFFF3F5F8),
  fontFamily: 'Roboto',
),

      home: const LoginScreen(),
    );
  }
}
