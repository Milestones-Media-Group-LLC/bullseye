import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'unslop_tokens.dart';

/// Theme variants. MD3 riffs keep surfaces near-neutral and accent rare.
enum UnslopThemeVariant {
  graphite,
  warm,
  ink,
  materialQuiet,
  materialTonal,
  materialNeutral,
}

class UnslopTheme {
  static ThemeData of(UnslopThemeVariant variant, {bool dark = true}) {
    return switch (variant) {
      UnslopThemeVariant.graphite => _build(
          dark: dark,
          page: dark ? UnslopColors.graphitePage : UnslopColors.graphiteLightPage,
          card: dark ? UnslopColors.graphiteCard : UnslopColors.graphiteLightCard,
          raised: dark ? UnslopColors.graphiteRaised : UnslopColors.graphiteLightRaised,
          primaryText: dark ? UnslopColors.graphitePrimaryText : UnslopColors.graphiteLightPrimaryText,
          secondaryText: dark ? UnslopColors.graphiteSecondaryText : UnslopColors.graphiteLightSecondaryText,
          mutedText: dark ? UnslopColors.graphiteMutedText : UnslopColors.graphiteLightMutedText,
          accent: UnslopColors.accentWarm,
          seed: UnslopColors.accentWarm,
          useMaterial3: true,
        ),
      UnslopThemeVariant.warm => _build(
          dark: dark,
          page: dark ? UnslopColors.warmPage : UnslopColors.warmLightPage,
          card: dark ? UnslopColors.warmCard : UnslopColors.warmLightCard,
          raised: dark ? UnslopColors.warmRaised : UnslopColors.warmLightRaised,
          primaryText: dark ? UnslopColors.warmPrimaryText : UnslopColors.warmLightPrimaryText,
          secondaryText: dark ? UnslopColors.warmSecondaryText : UnslopColors.warmLightSecondaryText,
          mutedText: dark ? UnslopColors.warmMutedText : UnslopColors.warmLightMutedText,
          accent: UnslopColors.accentWarm,
          seed: UnslopColors.accentWarm,
          useMaterial3: true,
        ),
      UnslopThemeVariant.ink => _build(
          dark: dark,
          page: dark ? UnslopColors.inkPage : UnslopColors.inkLightPage,
          card: dark ? UnslopColors.inkCard : UnslopColors.inkLightCard,
          raised: dark ? UnslopColors.inkRaised : UnslopColors.inkLightRaised,
          primaryText: dark ? UnslopColors.inkPrimaryText : UnslopColors.inkLightPrimaryText,
          secondaryText: dark ? UnslopColors.inkSecondaryText : UnslopColors.inkLightSecondaryText,
          mutedText: dark ? UnslopColors.inkMutedText : UnslopColors.inkLightMutedText,
          accent: UnslopColors.accentCool,
          seed: UnslopColors.accentCool,
          useMaterial3: true,
        ),
      UnslopThemeVariant.materialQuiet => _materialQuiet(dark),
      UnslopThemeVariant.materialTonal => _materialTonal(dark),
      UnslopThemeVariant.materialNeutral => _materialNeutral(dark),
    };
  }

  static ThemeData _build({
    required bool dark,
    required Color page,
    required Color card,
    required Color raised,
    required Color primaryText,
    required Color secondaryText,
    required Color mutedText,
    required Color accent,
    required Color seed,
    required bool useMaterial3,
  }) {
    final baseText = GoogleFonts.interTextTheme(
      dark ? ThemeData.dark().textTheme : ThemeData.light().textTheme,
    ).apply(
      bodyColor: primaryText,
      displayColor: primaryText,
    );

    final scheme = useMaterial3
        ? ColorScheme.fromSeed(
            seedColor: seed,
            brightness: dark ? Brightness.dark : Brightness.light,
            primary: accent,
            surface: page,
            surfaceContainerLowest: dark ? page.withValues(alpha: 0.8) : page,
            surfaceContainerLow: card,
            surfaceContainer: raised,
            surfaceContainerHigh: raised,
            surfaceContainerHighest: raised,
            onSurface: primaryText,
            onSurfaceVariant: secondaryText,
          )
        : ColorScheme.fromSeed(
            seedColor: seed,
            brightness: dark ? Brightness.dark : Brightness.light,
          );

    return ThemeData(
      useMaterial3: true,
      brightness: dark ? Brightness.dark : Brightness.light,
      scaffoldBackgroundColor: page,
      colorScheme: scheme.copyWith(
        primary: accent,
        onPrimary: dark ? UnslopColors.graphiteDeep : Colors.white,
        surface: page,
        onSurface: primaryText,
        onSurfaceVariant: secondaryText,
      ),
      textTheme: baseText.copyWith(
        displayLarge: baseText.displayLarge?.copyWith(
          fontSize: 56,
          fontWeight: FontWeight.w500,
          letterSpacing: -1.2,
          height: 1.05,
        ),
        headlineMedium: baseText.headlineMedium?.copyWith(
          fontSize: 32,
          fontWeight: FontWeight.w500,
          height: 1.15,
        ),
        titleMedium: baseText.titleMedium?.copyWith(
          fontSize: 15,
          fontWeight: FontWeight.w500,
        ),
        bodyMedium: baseText.bodyMedium?.copyWith(
          fontSize: 14,
          height: 1.45,
          color: secondaryText,
        ),
        labelSmall: baseText.labelSmall?.copyWith(
          fontSize: 12,
          color: mutedText,
          letterSpacing: 0,
        ),
      ),
      cardTheme: CardThemeData(
        color: card,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(UnslopRadius.card),
          side: BorderSide(color: primaryText.withValues(alpha: 0.08)),
        ),
        margin: EdgeInsets.zero,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: dark ? primaryText : accent,
          foregroundColor: dark ? UnslopColors.graphiteDeep : Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(
            horizontal: UnslopSpacing.xl,
            vertical: UnslopSpacing.md,
          ),
          minimumSize: const Size(0, 44),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(UnslopRadius.control),
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: accent,
          foregroundColor: dark ? UnslopColors.graphiteDeep : Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(
            horizontal: UnslopSpacing.xl,
            vertical: UnslopSpacing.md,
          ),
          minimumSize: const Size(0, 44),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(UnslopRadius.control),
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: raised,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(UnslopRadius.control),
          borderSide: BorderSide(color: primaryText.withValues(alpha: 0.08)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(UnslopRadius.control),
          borderSide: BorderSide(color: primaryText.withValues(alpha: 0.08)),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: UnslopSpacing.lg,
          vertical: UnslopSpacing.md,
        ),
      ),
      dividerColor: primaryText.withValues(alpha: 0.08),
    );
  }

  /// Quiet MD3: near-neutral surfaces, accent only on primary actions.
  static ThemeData _materialQuiet(bool dark) {
    final seed = dark ? UnslopColors.accentCool : UnslopColors.accentWarm;
    final scheme = ColorScheme.fromSeed(
      seedColor: seed,
      brightness: dark ? Brightness.dark : Brightness.light,
      surface: dark ? UnslopColors.graphitePage : UnslopColors.graphiteLightPage,
    );
    return _build(
      dark: dark,
      page: scheme.surface,
      card: scheme.surfaceContainer,
      raised: scheme.surfaceContainerHigh,
      primaryText: scheme.onSurface,
      secondaryText: scheme.onSurfaceVariant,
      mutedText: scheme.onSurfaceVariant.withValues(alpha: 0.7),
      accent: scheme.primary,
      seed: seed,
      useMaterial3: true,
    );
  }

  /// Tonal MD3 riff: full tonal palette but surfaces stay low-chroma.
  static ThemeData _materialTonal(bool dark) {
    final seed = UnslopColors.accentNatural;
    final scheme = ColorScheme.fromSeed(
      seedColor: seed,
      brightness: dark ? Brightness.dark : Brightness.light,
    );
    return _build(
      dark: dark,
      page: scheme.surface,
      card: scheme.surfaceContainerLow,
      raised: scheme.surfaceContainerHigh,
      primaryText: scheme.onSurface,
      secondaryText: scheme.onSurfaceVariant,
      mutedText: scheme.onSurfaceVariant.withValues(alpha: 0.65),
      accent: scheme.primary,
      seed: seed,
      useMaterial3: true,
    );
  }

  /// Neutral MD3: pure grey surfaces + one controlled accent.
  static ThemeData _materialNeutral(bool dark) {
    final scheme = ColorScheme.fromSeed(
      seedColor: UnslopColors.accentWarm,
      brightness: dark ? Brightness.dark : Brightness.light,
      surface: dark ? const Color(0xFF1A1A1A) : const Color(0xFFF5F5F5),
    );
    return _build(
      dark: dark,
      page: scheme.surface,
      card: scheme.surfaceContainer,
      raised: scheme.surfaceContainerHighest,
      primaryText: scheme.onSurface,
      secondaryText: scheme.onSurfaceVariant,
      mutedText: scheme.onSurfaceVariant.withValues(alpha: 0.6),
      accent: scheme.primary,
      seed: UnslopColors.accentWarm,
      useMaterial3: true,
    );
  }

  // Convenience aliases
  static ThemeData graphiteDark() => of(UnslopThemeVariant.graphite, dark: true);
  static ThemeData graphiteLight() => of(UnslopThemeVariant.graphite, dark: false);
  static ThemeData warmDark() => of(UnslopThemeVariant.warm, dark: true);
  static ThemeData inkDark() => of(UnslopThemeVariant.ink, dark: true);
}
