/// Unslop design tokens for Flutter.
/// Adapted from heydamir/unslop references/tokens.md (CC-BY-4.0).
/// Credit: Damir Sokolovsky (@heydamir).
library;

import 'package:flutter/material.dart';

class UnslopSpacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double xxl = 24;
  static const double xxxl = 32;
  static const double huge = 48;
  static const double massive = 64;
}

class UnslopRadius {
  static const double keycap = 6;
  static const double control = 10;
  static const double card = 16;
  static const double panel = 20;
}

class UnslopMotion {
  static const Duration press = Duration(milliseconds: 140);
  static const Duration hover = Duration(milliseconds: 160);
  static const Duration entrance = Duration(milliseconds: 360);
  static const Curve ease = Curves.easeOutCubic;
}

/// Neutral ramps + world-tinted variants. Surfaces stay near-grey.
class UnslopColors {
  // Graphite (default apps/dashboards)
  static const Color graphiteDeep = Color(0xFF0F0F10);
  static const Color graphitePage = Color(0xFF141415);
  static const Color graphiteCard = Color(0xFF19191B);
  static const Color graphiteRaised = Color(0xFF232325);
  static const Color graphitePrimaryText = Color(0xFFEDEDED);
  static const Color graphiteSecondaryText = Color(0xFFA1A1A6);
  static const Color graphiteMutedText = Color(0xFF85858B);

  static const Color graphiteLightPage = Color(0xFFFAFAFA);
  static const Color graphiteLightCard = Color(0xFFFFFFFF);
  static const Color graphiteLightRaised = Color(0xFFF4F4F5);
  static const Color graphiteLightPrimaryText = Color(0xFF171717);
  static const Color graphiteLightSecondaryText = Color(0xFF525252);
  static const Color graphiteLightMutedText = Color(0xFF737373);

  // Warm (paper, craft, human)
  static const Color warmDeep = Color(0xFF12110F);
  static const Color warmPage = Color(0xFF161513);
  static const Color warmCard = Color(0xFF1C1A18);
  static const Color warmRaised = Color(0xFF262421);
  static const Color warmPrimaryText = Color(0xFFEFE9DE);
  static const Color warmSecondaryText = Color(0xFFAAA398);
  static const Color warmMutedText = Color(0xFF8A847A);

  static const Color warmLightPage = Color(0xFFF7F4EE);
  static const Color warmLightCard = Color(0xFFFDFBF7);
  static const Color warmLightRaised = Color(0xFFEFE9DF);
  static const Color warmLightPrimaryText = Color(0xFF1F1B16);
  static const Color warmLightSecondaryText = Color(0xFF5E554A);
  static const Color warmLightMutedText = Color(0xFF7B7266);

  // Ink (night, technical, sky)
  static const Color inkDeep = Color(0xFF07080D);
  static const Color inkPage = Color(0xFF0B0D14);
  static const Color inkCard = Color(0xFF11141C);
  static const Color inkRaised = Color(0xFF1A1E28);
  static const Color inkPrimaryText = Color(0xFFEEF0F5);
  static const Color inkSecondaryText = Color(0xFFA3A9B8);
  static const Color inkMutedText = Color(0xFF7A8296);

  static const Color inkLightPage = Color(0xFFF5F7FA);
  static const Color inkLightCard = Color(0xFFFFFFFF);
  static const Color inkLightRaised = Color(0xFFECEFF4);
  static const Color inkLightPrimaryText = Color(0xFF111827);
  static const Color inkLightSecondaryText = Color(0xFF4B5565);
  static const Color inkLightMutedText = Color(0xFF6B7487);

  // Semantic
  static const Color positiveDark = Color(0xFF4CC38A);
  static const Color positiveLight = Color(0xFF16A34A);
  static const Color negativeDark = Color(0xFFE5484D);
  static const Color negativeLight = Color(0xFFDC2626);

  // Accents from worlds (not purple-blue)
  static const Color accentWarm = Color(0xFFD97706); // amber
  static const Color accentCool = Color(0xFF0EA5E9); // sky
  static const Color accentNatural = Color(0xFF65A30D); // moss
  static const Color accentInk = Color(0xFF6366F1); // restrained indigo only if brand demands
}
