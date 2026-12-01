# Bullseye brand system

Status: Direct Hit visual assets implemented; pending maintainer approval.

## Identity

| Element | Definition |
| --- | --- |
| Product name | Bullseye |
| Primary tagline | See the codebase. Hit the target. |
| Agent-facing line | Give every agent a clear target. |
| Brand metaphor | A faceted dart strikes the center of a target: focused context, directed action, verified impact. |
| Category | Local, framework-aware architectural intelligence |
| Initial ecosystem | Dart and Flutter |
| Audience | Developers, platform engineers, and AI coding agents |
| Product promise | Give developers and agents targeted, inspectable code context and architecture findings. |
| Flutter Unslop tagline | Hit the screen you meant. |
| Attribution | Milestones Media Group |

Bullseye is tooling for people and agents, not an AI model or a replacement for the compiler, analyzer, or tests.

### The metaphor

A dart needs a target. An agent needs context. The name connects the language ecosystem with a familiar act of precision. The target represents the workspace and relevant code; the original angular fletching represents the Dart ecosystem; the flight path represents an agent's directed workflow; the center represents the selected code or finding. The tool guides the developer or agent, rather than claiming to execute autonomous changes or guarantee their correctness.

### Message hierarchy

1. **See the codebase.** Start with a concise project map and source relationships.
2. **Hit the target.** Locate relevant code and evaluate architecture rules using inspectable evidence.
3. **Verify the change.** Use the analyzer and tests; Bullseye helps make the output easier to consume.

Use the short sequence **Map. Inspect. Verify.** as a repeatable product signature. In campaign or illustration copy, the supporting rhythm is **Map the field. Aim at the relevant code. Verify the impact.** Keep these roles distinct: the primary tagline is the promise, the agent-facing line is the audience hook, and the signature is the workflow.

## Copy library

**GitHub repository description (proposed):**

> Local, framework-aware architectural intelligence for Dart and Flutter. Code graphs, policy findings, and targeted context for developers and AI agents.

**One sentence:**

> Bullseye maps Dart and Flutter workspaces, surfaces framework-aware findings, and provides targeted context through a CLI and MCP server, and surfaces file-level warnings through a Dart analyzer plugin.

**Short introduction:**

> A dart needs a target. An agent needs context. Bullseye gives developers and AI coding agents a concise project map, inspectable architecture findings, and focused diagnostic context. It runs locally, integrates file-level warnings into the Dart analyzer, and works alongside the official Dart MCP server and test runner.

**Long-term direction:**

> Architectural intelligence for AI-native software development.

Reserve the long-term wording for vision or roadmap content. Do not represent full semantic resolution, incremental graph projections, PR review automation, or validated token savings as shipped features.

## Voice

Precise, grounded, direct, and confident. Use active verbs: map, inspect, locate, query, verify. Describe the available evidence and its limits. Avoid inflated AI claims, military imagery, and language that equates a heuristic finding with a proven defect.

Use **Bullseye** for the product; use lowercase `bullseye` for commands, package names, identifiers, and configuration keys. Keep existing tool names and rule IDs stable.

## Visual direction

The identity should evoke a precise analytical instrument using the recognizable game of darts as its metaphor, not a weapon, sport mascot, or AI chatbot. Use a sparse technical aesthetic, asymmetric composition when useful, and one warm accent. No gradients, neon glow, or generic AI brain motifs.

Proposed design tokens (not application theme changes):

| Token | Hex | Use |
| --- | --- | --- |
| Graphite | `#15191E` | Dark field, primary ink on light surfaces |
| Paper | `#F5F3EF` | Light field, primary ink on dark surfaces |
| Slate | `#5F6873` | Secondary text on light surfaces |
| Mist | `#B7C0CA` | Secondary text on dark surfaces |
| Signal orange | `#FF7139` | Accent on dark surfaces |
| Burnt orange | `#AA3511` | Accent text and controls on light surfaces |

Prefer system sans-serif or a neutral geometric sans for prose; use system monospace for code and graph labels. Use a 4 px spacing grid. Use color to draw attention to a single focus, not to decorate every item.

### Mark and wordmark — Direct Hit

The preferred concept is **Direct Hit**: a compact concentric target and a single recognizable dart with original geometric fletching striking its center. Use an angular silhouette and independently constructed triangular fins to evoke the developer-tool ecosystem. The target is not a reticle; the visible shaft and tip make the darts metaphor unmistakable.

The wordmark is **Bullseye**, with a neutral, confident sans-serif base and an optional custom angular lowercase y as a subtle fletching reference. The primary mark does the visual storytelling. Preserve readability; do not replace multiple letters with symbols.

See the [logo and wordmark creative brief](brand/logo-creative-brief.md) for three distinct concept directions, layout, production requirements, and acceptance criteria.

### Ecosystem trademark boundary

The [Dart brand guidelines](https://dart.dev/brand) prohibit incorporating Dart trademarks into another product's branding or modifying its logo without permission. The [Flutter brand guidelines](https://docs.flutter.dev/brand) similarly restrict use of Flutter trademarks. Use original geometry, not traced, recolored, rotated or embedded official assets or confusingly similar shapes. Do not suggest official Google affiliation. No trademark clearance or permission has been obtained. Keep any separately permitted ecosystem logos distinct from the Bullseye mark.

## Repository presentation

Use the product name and primary tagline on the root README. Lead with the actual value to a developer, then installation, CLI and MCP usage, architecture, and limits. Keep the full Flutter Unslop attribution.

Suggested GitHub topics for maintainers to apply:
`dart`, `flutter`, `mcp`, `static-analysis`, `developer-tools`, `code-graph`, `software-architecture`, `state-management`.

The repository is currently private. This guide does not change repository visibility, licensing, or distribution policy.

## Visual preview

<p align="center">
  <img src="brand/assets/wordmark-readme.svg" alt="Bullseye wordmark: a dart hitting the center of a concentric target" width="440">
</p>

Use the [asset library](brand/assets) for theme-specific, monochrome and social-preview variants. The implemented mark uses the standalone dart-and-target symbol with conventional lettering, rather than a modified lowercase y.
