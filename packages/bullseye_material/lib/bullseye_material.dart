import 'package:bullseye_core/bullseye_core.dart';

const bullseyePlugin = MaterialPlugin();

class MaterialPlugin extends BullseyePlugin {
  const MaterialPlugin() : super(id: 'material', advice: '');

  @override
  List<Hit> scan(ParsedFile file) {
    if (!imports(file, 'package:flutter/material.dart')) return const [];
    return scanLines(file, [
      LineRule(
        group: 'ux',
        rule: 'ux.purple_seed',
        pattern: r'Colors\.deepPurple|Colors\.purpleAccent|primarySwatch\s*:\s*Colors\.purple',
        fix: 'One accent from the product. Purple is the Material template, not a brand.',
      ),
      LineRule(
        group: 'ux',
        rule: 'ux.fullscreen_spinner',
        pattern: r'CircularProgressIndicator\s*\(',
        fix: 'If this replaces the scaffold, keep the bar and mark the region. A refresh must not clear the page.',
      ),
      LineRule(
        group: 'ux',
        rule: 'ux.heavy_type',
        pattern: r'FontWeight\.(bold|w8\d\d|w9\d\d)',
        fix: 'Weight 400 or 500. Hierarchy comes from size and color.',
      ),
      LineRule(
        group: 'ux',
        rule: 'ux.template_font',
        pattern: r'GoogleFonts\.(poppins|montserrat|plusJakartaSans)',
        fix: 'Use the family the direction names, usually the theme.',
      ),
      LineRule(
        group: 'ux',
        rule: 'ux.glass',
        pattern: r'\bBackdropFilter\s*\(',
        fix: 'A raised surface and a hairline. Blur is the Material template.',
      ),
      LineRule(
        group: 'ux',
        rule: 'ux.material.card_elevation',
        pattern: r'elevation\s*:\s*(?:[4-9]|\d{2,})',
        fix: 'A hairline, or no shadow. Elevation is not hierarchy.',
      ),
    ]);
  }
}
