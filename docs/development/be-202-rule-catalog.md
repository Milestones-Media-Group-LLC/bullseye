# BE-202: domain-owned rule catalog

Refs #19. Stacked on BE-201 (#46); merge only after the predecessor is accepted and this branch is retargeted to main and revalidated.

The core registry is immutable, sorted by stable dotted ID, rejects duplicate domain IDs,
duplicate rule IDs and diagnostic-name collisions, and offers explicit nullable lookup or
throwing required lookup. Scope filtering distinguishes 44 file rules from one workspace
rule. The diagnostic fallback is not a domain rule.

All nine existing domains own their definitions. Existing scan paths now read rule ID,
category and remediation from those definitions. The generator remains plugin assembly only.
The CLI assembly exports the catalog for the native adapter's subsequent BE-301 migration.
The native analyzer's legacy list/fallback is not changed in this PR; Grok owns that migration.
No new scanner behavior, severity change, Flutter runtime dependency or policy change is intended.

Existing text and whole-file checks remain pattern evidence even when gated by syntax or imports.
Subjective style checks are classified as style advisory; other current heuristics conservatively
remain probable anti-patterns. No correctness or semantic-evidence upgrade is implied. Policy
classification and disposition integration remain BE-203 work. Legacy warnings and Hit output
remain unchanged. Future semantic rules must resolve actual Flutter/Material/Cupertino elements,
including aliases, re-exports and shadowed names, before claiming semantic evidence.

Tests freeze the prior 44 native rule IDs as a compatibility fixture, verify catalog scope,
diagnostic parity, collisions, unknown lookup, defensive copying and representative emissions.
Full positive/negative coverage of all scanner behaviors and runtime native adapter parity are
not claimed here. Grok and CI must run build/analyze/test against the exact head, including
existing domain and graph fixtures. No local Dart execution by ChatGPT.
