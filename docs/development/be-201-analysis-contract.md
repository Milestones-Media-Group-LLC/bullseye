# ADR: BE-201 canonical finding and analysis capability model

Status: proposed; requires review and exact-head execution. Refs #18, #16, #17.

## Decision
Finding is the Object of Importance. Introduce immutable, additive pure-Dart types in
`bullseye_core/lib/src/analysis_contract.dart`, exported by the existing public library.
RuleDefinition owns stable dotted identity, classification, scope, declared capability,
default severity and remediation. A raw finding carries an observation, optional inference
and typed evidence. Its ID is snapshot-local. Effective severity and suppression will be
separate policy projections (BE-203), not mutations. Registry and diagnostic collision checks
are BE-202. The existing Hit, Graph schema v2, scan and policy paths remain byte-compatible.

SourceSpan uses normalized workspace-relative paths and zero-based UTF-16 offsets/lengths,
with one-based line/column projection from the exact snapshot source. No synthetic span for
workspace-only evidence. Legacy line-only hits stay legacy: never manufacture offsets or
upgrade heuristic evidence. Migration later requires actual source provenance, exact rule
identity and explicit compatibility projection. Existing Hit wire fields are unchanged.

Evidence is a sealed union (pattern, syntax, semantic, graph, policy). A resolved semantic
producer must use actual library/element identity, not a string, regex or import guess.
Graph evidence must cite nodes; it does not necessarily prove a semantic relationship.
Policy evidence describes declared constraints rather than replacing source evidence.
Required capability is an eligibility condition, not a confidence score or severity.
No claim of semantic correctness arises solely from constructing a SemanticEvidence object.

AnalysisOutcome distinguishes complete, partial, unavailable and failed; snapshot capabilities
and per-rule outcomes are explicit. Missing capability is unavailable, never clean analysis.
The immutable snapshot currently stores source text and capability inventory, not mutable
analyzer AST objects. Resolver adapters retain SDK handles outside this contract. The
implementation of actual analysis orchestration, rule scheduling, span/source cross-validation,
sorting, policy, registry and graph serialization is subsequent work. No Flutter runtime,
analyzer-server or transport dependency added to core.

## Evidence and compatibility
Base main: 11bbd8e935987c47f0eccb55ba7c128afc26b69a. Historical Grok validation #16/#17 at
2195dcb63059a165cd98b543f50920684d587ecd (before SDK modernization).
Native name state_flag_soup; dotted identity state.flag_soup. Native severity override can
change severity while STATIC_WARNING remains; false omits that code. Current ranges are
trimmed lines, not token spans. Root registration is required before official Dart MCP
analysis results can be trusted. Current adapter does not load bullseye.json.
Post-modernization baseline and external SDK activation require fresh runtime evidence.

## Flutter direction
Latest stable Dart and Flutter are the development baseline. Keep core and domain scanners
pure Dart. Resolve the target's SDK and package configuration through the analyzer; identify
Flutter, Material and Cupertino by authoritative declaring library and resolved element
identity (including aliases, re-exports, inheritance and shadowed names). Framework knowledge
belongs to existing domain packages; use real Flutter fixture applications with widgets,
Material, Cupertino and negative controls. No desktop app or platform-specific expansion.
When resolution is incomplete, report reduced capability; do not silently promote syntax to
semantics. Grok investigates adapter feasibility and validates on the real SDK; no parallel
edits to the same branch without coordination.

## Validation and limits
Tests are authored, not executed by ChatGPT. Grok/CI must run bootstrap, build, analyze,
test and targeted core tests on the exact PR head. Formal baseline acceptance and maintainer
approval remain integration gates. No behavioral rule migration or native adapter changes
in this PR. Registry inventory, policy and semantic graph work remain separate tasks.
