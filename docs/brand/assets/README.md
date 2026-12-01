# Bullseye visual assets

The Direct Hit visual identity is supplied as editable SVG artwork. All mark and wordmark geometry is outlined; the hero tagline and descriptor remain editable text.

<p align="center">
  <img src="hero-dark.svg" alt="Bullseye — See the codebase. Hit the target." width="100%">
</p>

| Asset | Usage |
| --- | --- |
| [mark-light.svg](mark-light.svg) / [mark-dark.svg](mark-dark.svg) | Transparent standalone mark on light / dark surfaces. |
| [wordmark-light.svg](wordmark-light.svg) / [wordmark-dark.svg](wordmark-dark.svg) | Horizontal brand lockup. |
| [mark-mono-light.svg](mark-mono-light.svg) / [mark-mono-dark.svg](mark-mono-dark.svg) | One-color mark. |
| [wordmark-mono-light.svg](wordmark-mono-light.svg) / [wordmark-mono-dark.svg](wordmark-mono-dark.svg) | One-color horizontal lockup. |
| [hero-light.svg](hero-light.svg) / [hero-dark.svg](hero-dark.svg) | README hero and 1280 × 640 social-preview source. |
| [avatar.svg](avatar.svg) | 512 × 512 square avatar source, with circular-crop safe spacing. |

The documentation embeds a single SVG with a standard HTML image tag, matching the SHAmen repository. The dark hero and the [opaque README wordmark](wordmark-readme.svg) are readable on either GitHub theme. Transparent light/dark and monochrome master files remain available for other uses.

## Raster export

Use the SVG masters as the source of truth. For example, with Inkscape installed:

```sh
inkscape hero-dark.svg --export-filename=social-preview.png
inkscape avatar.svg --export-filename=avatar.png
inkscape mark-dark.svg --export-width=32 --export-height=32 --export-filename=favicon-32.png
```

GitHub social previews and repository-owner avatars must be uploaded in the applicable GitHub settings; adding files to the repository does not set those images. Use the dark hero as the default social preview.

## Construction and typography

The dart and rings use original path geometry. The wordmark is outlined from Inter Display Semibold, with tightened tracking. Inter is by the Inter Project Authors and is distributed under the [SIL Open Font License 1.1](https://github.com/rsms/inter/blob/master/LICENSE.txt). No font software is redistributed here. Hero text uses a system sans-serif fallback when Inter is unavailable. The geometry is independent of font availability.

Do not use an official Dart or Flutter logo as the fletching. The mark is an original illustration of a dart and target, not an official ecosystem mark or endorsement.

This asset set is proposed for maintainer approval. Trademark and naming clearance remain separate from design approval.
