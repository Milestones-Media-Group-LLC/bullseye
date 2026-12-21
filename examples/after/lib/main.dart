import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'route_board_controller.dart';

void main() {
  runApp(const ProviderScope(child: RouteBoardApp()));
}

class RouteBoardApp extends StatelessWidget {
  const RouteBoardApp({this.day, super.key});

  final DateTime? day;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Routes',
      theme: _theme(dark: false),
      darkTheme: _theme(dark: true),
      themeMode: ThemeMode.dark,
      debugShowCheckedModeBanner: false,
      home: RouteBoardScreen(day: day),
    );
  }
}

/// Graphite page, one brass accent. Not a purple seed.
ThemeData _theme({required bool dark}) {
  const brass = Color(0xFFD6A15C);
  final scheme = ColorScheme.fromSeed(
    seedColor: brass,
    brightness: dark ? Brightness.dark : Brightness.light,
  );
  return ThemeData(
    colorScheme: scheme,
    scaffoldBackgroundColor: dark
        ? const Color(0xFF141415)
        : const Color(0xFFFAFAFA),
    useMaterial3: true,
  );
}
