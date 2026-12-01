# Bullseye — logo and wordmark creative brief

**Status:** Direct Hit artwork implemented in [assets](assets) for maintainer approval. Alternative concepts remain exploratory; no trademark clearance is implied.

## Creative thesis

A dart needs a target. An agent needs context.

Bullseye turns the double meaning of dart into a product identity: a recognizable dart striking the precise center of a target, with original angular fletching that evokes the Dart language ecosystem without reproducing its trademark. The flight path also communicates agentic direction: a task is guided through the code graph toward the relevant source and then verified.

The logo should feel like a developer instrument, not a sports team, game app, or weapon sight.

## Concept directions

### A — Direct Hit (recommended primary)

The most immediate expression of the product name.

- **Target:** two concentric circular rings around a small, clearly visible center. Use negative space to keep the rings separated.
- **Dart:** a single shaft angled down and left from the upper right, ending exactly at the target center. Show a clearly distinguishable tip and tail. Keep the dart visually in front of the rings using a clean negative-space knockout.
- **Fletching:** two or three independently drawn triangular fins along the shaft. Their angular planes suggest technical geometry, but the silhouette must not reproduce the official Dart symbol.
- **Wordmark:** plain, title-case Bullseye beside the mark. Optionally give the lowercase y an angled terminal that echoes the dart tail, without impairing legibility.
- **Color:** graphite/paper target with signal orange applied to the dart or impact point as one focal accent.
- **Strength:** clearly reads as a dart hitting a bullseye at a glance and works independently of the wordmark.
- **Risk:** excessive concentric circles or radial ticks would make it resemble a reticle. Avoid crosshairs, motion blur and extra decoration.

### B — Guided Flight

The strongest agentic interpretation.

- **Target:** two compact rings and a distinct endpoint.
- **Dart:** a short angular dart on a diagonal leading to the center, with original faceted fins.
- **Agentic path:** a small pair of preceding graph nodes connected by a single line to suggest selected context and directed movement. The path must end in the dart, not look like an electrical circuit or orbit.
- **Wordmark:** simple Bullseye with a compact spacing rhythm; no custom letter substitution.
- **Color:** neutral path and rings, signal orange for the terminal dart/center.
- **Strength:** explains the context-to-action workflow in larger brand surfaces.
- **Risk:** the path can become visually busy. At avatar sizes, remove the optional nodes; the dart and target must still read.

### C — Precision Type

A wordmark-led interpretation.

- **Mark:** a highly reduced target with an angled dart overlapping its outer ring and terminating at center.
- **Wordmark:** Bullseye is the hero. Explore one custom y with a triangular terminal echoing fletching, keeping the rest of the letters conventional. Do not use an official ecosystem logo as a letter.
- **Color:** graphite/paper wordmark and one orange focal detail.
- **Strength:** strong horizontal lockup for documentation, package pages and developer tools.
- **Risk:** custom lettering is harder to read at small sizes. The standalone mark must remain usable without text.

## Direction decision

Develop **Direct Hit** first as the primary symbol. Treat Guided Flight as a possible larger-scale illustration or social-preview motif, and Precision Type as a secondary wordmark exploration. The three directions are alternatives, not three separate product brands.

## Visual and typographic system

Use the tokens from the [brand guide](../brand.md): graphite (#15191E), paper (#F5F3EF), signal orange (#FF7139) on dark backgrounds, and burnt orange (#AA3511) for accent text on light backgrounds. Slate and mist are supporting neutrals. Do not introduce official Dart or Flutter logo colors as a way to mimic their marks.

Build on a 64-unit design grid, with an approximately 4-unit outer safety margin and consistent optical weight. Test the silhouette without color. Use a neutral geometric or humanist sans serif for the wordmark, medium to semibold. Verify the chosen font's license before distributing outlines or fonts; do not redistribute an unlicensed font.

The default lockup is symbol left, wordmark right. Preserve clear space of at least one center-dot diameter around the mark. Do not lock the tagline inside the small-scale icon.

## Messaging hierarchy

| Role | Copy |
| --- | --- |
| Primary tagline | See the codebase. Hit the target. |
| Agent-facing line | Give every agent a clear target. |
| Operational signature | Map. Inspect. Verify. |
| Campaign hook | A dart needs a target. An agent needs context. |
| Supporting rhythm | Map the field. Aim at the relevant code. Verify the impact. |
| Flutter Unslop | Hit the screen you meant. |

The tagline conveys intent, not a guarantee of correctness. Alternative exploration: **Aim with context. Hit with confidence.** Use only one primary tagline per lockup or campaign.

## Production deliverables (next visual pass)

| Asset | Format and acceptance |
| --- | --- |
| Standalone mark | Editable SVG; full color and monochrome; clear at 16, 24, 32 and 64 px |
| Horizontal wordmark | Editable SVG; light and dark variants; readable at narrow documentation widths |
| Stacked lockup | SVG; optional for square or portrait layouts |
| Product avatar | Square 512 × 512 PNG with safe padding for circular crops |
| GitHub social preview | 1280 × 640 PNG; mark, Bullseye wordmark, primary tagline and short product descriptor |
| README hero | Lightweight SVG or PNG with light/dark treatment and meaningful alt text |
| Favicon | SVG and PNG sizes 16, 32 and 48 px |
| Master sources | Editable vector paths, palette, font identification and license record |

Keep finished assets under `docs/brand/assets/`. Use original shapes, and retain source files alongside any derived images. Editable SVG marks, wordmarks, monochrome variants, hero graphics and avatar are now in [assets](assets). Raster exports can be derived from the SVG masters. Final acceptance and external settings changes remain subject to maintainer approval.

## Acceptance checklist

- [ ] A viewer recognizes a dart and target without reading the name.
- [ ] The shaft visibly ends at the center; the fletching is original and clearly attached to the shaft.
- [ ] The silhouette does not resemble a copied Dart or Flutter logo.
- [ ] No crosshairs, weapon imagery, sport mascot, generic AI brain, glow, or gradients.
- [ ] The mark remains recognizable at 16 and 24 px and in one color.
- [ ] The wordmark reads Bullseye immediately; any custom letter is subtle.
- [ ] The primary tagline remains readable at intended README/social sizes.
- [ ] Light/dark contrast, clear space and circular avatar crop are tested.
- [ ] Source vectors and any font licenses are recorded.
- [ ] Maintainer approves the identity and reviews trademark clearance before public use.

## Trademark and affiliation

Google's [Dart brand guidelines](https://dart.dev/brand) prohibit combining the official Dart marks into another product logo without permission; the [Flutter brand guidelines](https://docs.flutter.dev/brand) likewise restrict incorporation. A direct official-logo-as-fletching implementation is therefore excluded unless the appropriate written permission is obtained. The proposed fletching uses independently constructed geometric fins, not a traced or recolored logo. The overall brand must remain independently recognizable; visual inspiration is not a substitute for trademark clearance.

Dart and Flutter are ecosystem compatibility references, not endorsements. No official affiliation, license grant for the official logos, or naming clearance is implied.
