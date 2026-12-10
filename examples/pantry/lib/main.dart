import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'pantry_screen.dart';

void main() {
  runApp(const ProviderScope(child: PantryApp()));
}

class PantryApp extends StatelessWidget {
  const PantryApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Pantry',
      // Olive, from dried herbs and jar lids, not the Material template.
      theme: ThemeData(colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF5E6B3A))),
      home: const PantryScreen(),
    );
  }
}
