import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../data/store.dart';
import '../features/home_shell.dart';

class FloreriaPosApp extends StatelessWidget {
  const FloreriaPosApp({super.key, required this.store});
  final PosStore store;

  @override
  Widget build(BuildContext context) {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFF6D9773),
      brightness: Brightness.light,
    );
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Florería POS',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: colorScheme,
        scaffoldBackgroundColor: const Color(0xFFF6F1EB),
        textTheme: GoogleFonts.poppinsTextTheme(),
        cardTheme: CardThemeData(
          color: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
        ),
      ),
      home: PosHomeShell(store: store),
    );
  }
}
