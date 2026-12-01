import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'theme/unslop_theme.dart';

void main() {
  runApp(const ProviderScope(child: UnslopApp()));
}

final themeVariantProvider = StateProvider<UnslopThemeVariant>(
  (ref) => UnslopThemeVariant.graphite,
);

final themeModeProvider = StateProvider<ThemeMode>(
  (ref) => ThemeMode.system,
);

class UnslopApp extends ConsumerWidget {
  const UnslopApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final variant = ref.watch(themeVariantProvider);
    final mode = ref.watch(themeModeProvider);

    return MaterialApp(
      title: 'Unslop',
      theme: UnslopTheme.of(variant, dark: false),
      darkTheme: UnslopTheme.of(variant, dark: true),
      themeMode: mode,
      home: const HomeScreen(),
      debugShowCheckedModeBanner: false,
    );
  }
}

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final variant = ref.watch(themeVariantProvider);

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Unslop', style: theme.textTheme.headlineMedium),
              const SizedBox(height: 8),
              Text(
                'Quiet interfaces. Several themes. Material 3 riffs included.',
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(height: 32),
              Text('Current: ${variant.name}', style: theme.textTheme.titleMedium),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: UnslopThemeVariant.values.map((v) {
                  return FilterChip(
                    label: Text(v.name),
                    selected: variant == v,
                    onSelected: (_) =>
                        ref.read(themeVariantProvider.notifier).state = v,
                  );
                }).toList(),
              ),
              const Spacer(),
              FilledButton(
                onPressed: () {},
                child: const Text('Primary action'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
