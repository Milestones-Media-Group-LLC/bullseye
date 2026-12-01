# Bullseye brand system

Status: proposed brand direction for maintainer approval.

## Identity

| Element | Definition |
| --- | --- |
| Product name | Bullseye |
| Primary tagline | See the codebase. Hit the target. |
| Category | Local, framework-aware architectural intelligence |
| Initial ecosystem | Dart and Flutter |
| Audience | Developers, platform engineers, and AI coding agents |
| Product promise | Give developers and agents targeted, inspectable code context and architecture findings. |
| Flutter Unslop tagline | Hit the screen you meant. |
| Attribution | Milestones Media Group |

Bullseye is tooling for people and agents, not an AI model or a replacement for the compiler, analyzer, or tests.

### Message hierarchy

1. **See the codebase.** Start with a concise project map and source relationships.
2. **Hit the target.** Locate relevant code and evaluate architecture rules using inspectable evidence.
3. **Verify the change.** Use the analyzer and tests; Bullseye helps make the output easier to consume.

Use the short sequence **Map. Inspect. Verify.** as a repeatable product signature.

## Copy library

**GitHub repository description (proposed):**

> Local, framework-aware architectural intelligence for Dart and Flutter. Code graphs, policy findings, and targeted context for developers and AI agents.

**One sentence:**

> Bullseye maps Dart and Flutter workspaces, surfaces framework-aware findings, and provides targeted context through a CLI and MCP server.

**Short introduction:**

> See the codebase. Hit the target. Bullseye gives developers and AI coding agents a concise project map, inspectable architecture findings, and focused diagnostic context. It runs locally and works alongside the Dart analyzer and test runner.

**Long-term direction:**

> Architectural intelligence for AI-native software development.

Reserve the long-term wording for vision or roadmap content. Do not represent full semantic resolution, incremental graph projections, PR review automation, or validated token savings as shipped features.

## Voice

Precise, grounded, direct, and confident. Use active verbs: map, inspect, locate, query, verify. Describe the available evidence and its limits. Avoid inflated AI claims, military imagery, and language that equates a heuristic finding with a proven defect.

Use **Bullseye** for the product; use lowercase `bullseye` for commands, package names, identifiers, and configuration keys. Keep existing tool names and rule IDs stable.

## Visual direction

The identity should evoke a precise analytical instrument, not a weapon, sport mascot, or AI chatbot. Use a sparse technical aesthetic, asymmetric composition when useful, and one warm accent. No gradients, neon glow, or generic AI brain motifs.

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

### Mark direction (not a finalized logo)

A compact target formed from two geometric rings and a distinct focal point, with one intentional interruption to suggest graph navigation and selected context. It should read at 16 px, work in monochrome, and avoid weapon sights or a crosshair motif. Pair with the plain wordmark **Bullseye**. Design light and dark lockups, a square avatar, and a repository social preview once the direction is approved.

This guide proposes visual language; no final logo, typeface license, trademark clearance, or external brand availability assessment is implied.

## Repository presentation

Use the product name and primary tagline on the root README. Lead with the actual value to a developer, then installation, CLI and MCP usage, architecture, and limits. Keep the full Flutter Unslop attribution.

Suggested GitHub topics for maintainers to apply:
`dart`, `flutter`, `mcp`, `static-analysis`, `developer-tools`, `code-graph`, `software-architecture`, `state-management`.

The repository is currently private. This guide does not change repository visibility, licensing, or distribution policy.
