import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';

import 'route_board_screen.dart';

/// Theme shell for the before screen. The product is not purple, and Poppins
/// is not a direction. Both are here because this is what gets generated.
void main() {
  runApp(const ProviderScope(child: BeforeApp()));
}

class BeforeApp extends StatelessWidget {
  const BeforeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ScreenUtilInit(
      designSize: const Size(375, 812),
      builder: (context, child) {
        return MaterialApp(
          title: 'Routes',
          debugShowCheckedModeBanner: false,
          theme: ThemeData(
            colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
            textTheme: GoogleFonts.poppinsTextTheme(),
            useMaterial3: true,
          ),
          home: const RouteBoardScreen(),
        );
      },
    );
  }
}
