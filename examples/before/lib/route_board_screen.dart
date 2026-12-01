import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';

/// A second state machine beside the flags and the sealed type.
final routesProvider = FutureProvider<List<String>>((ref) async {
  await Future.delayed(const Duration(milliseconds: 500));
  return const ['Dock 4', 'Harbor loop', 'Yard 2', 'Mill road'];
});

/// One bool, held the Riverpod 1 way.
final boardBusyProvider = StateProvider<bool>((ref) => true);

/// A family that outlives the screen. Nothing about this id is documented.
final routeByIdProvider = Provider.family<String, String>((ref, id) => id);

/// Also a union. The flags and the [AsyncValue] are still in this file.
sealed class RouteStatus {}

final class RouteLoading extends RouteStatus {}

final class RouteReady extends RouteStatus {
  RouteReady(this.routes);

  final List<String> routes;
}

class RouteBoardScreen extends ConsumerStatefulWidget {
  const RouteBoardScreen({super.key});

  @override
  ConsumerState<RouteBoardScreen> createState() => _RouteBoardScreenState();
}

class _RouteBoardScreenState extends ConsumerState<RouteBoardScreen> {
  bool isLoading = true;
  bool hasError = false;
  List<String> items = [];

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    await Future.delayed(const Duration(milliseconds: 600));
    try {
      items = ['Dock 4', 'Harbor loop', 'Yard 2', 'Mill road'];
    } catch (_) {}
    setState(() {
      isLoading = false;
      hasError = items.isEmpty;
    });
    ref.read(boardBusyProvider.notifier).state = false;
  }

  @override
  Widget build(BuildContext context) {
    final controller = TextEditingController();
    final busy = ref.watch(boardBusyProvider);
    final AsyncValue<List<String>> asyncRoutes = ref.watch(routesProvider);
    final dock = ref.watch(routeByIdProvider('04'));
    final width = MediaQuery.of(context).size.width;
    final RouteStatus mode = isLoading ? RouteLoading() : RouteReady(items);
    print('build $width $dock ${mode.runtimeType}');

    return Scaffold(
      body: FutureBuilder<List<String>>(
        future: Future.delayed(const Duration(milliseconds: 400), () => items),
        builder: (context, snapshot) {
          try {
            if (isLoading || busy || hasError || asyncRoutes.isLoading) {
              return const Center(child: CircularProgressIndicator());
            }
            return Column(
              children: [
                // dart format off
                Text('Welcome back 👋', style: GoogleFonts.poppins(fontWeight: FontWeight.w800, fontSize: 28.sp)),
                // dart format on
                TextField(controller: controller),
                BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
                  child: Card(
                    elevation: 8,
                    color: Colors.deepPurple,
                    child: SizedBox(
                      width: 320.w,
                      child: ListView(
                        shrinkWrap: true,
                        children: [
                          for (final item in snapshot.data!)
                            ListTile(title: Text(item)),
                        ],
                      ),
                    ),
                  ),
                ),
                // dart format off
                FilledButton(
                  onPressed: () { ref.watch(boardBusyProvider.notifier).state = true; },
                  child: const Text('Reload'),
                ),
                // dart format on
              ],
            );
          } catch (_) {
            return const Text('Something went wrong');
          }
        },
      ),
    );
  }
}
