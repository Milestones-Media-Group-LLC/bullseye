# BE-401 — deterministic delivery projection plan

Status: preparatory design for #25, based on main 99f1fb0f0003c5ea4cac34e83db692d792fbec61.
Implementation and integration remain gated on BE-204 (#21) and BE-303 (#24).
No CLI/MCP production changes are made by this ADR. Confirm native parity and
review this proposal before implementing a new serialized shape.

## Elephant: accepted contracts

- BE-201: immutable Finding, typed Evidence, SourceSpan, snapshot capabilities
  and explicit Complete/Partial/Unavailable/Failure outcomes.
- BE-202: domain-owned RuleRegistry, 45 IDs, 44 file-level rules.
- BE-203: raw/effective separation through PolicyDecision and sealed eligible,
  suppressed and unavailable disposition; nested root-bounded PolicySnapshot.
- Graph v2 and v1 read compatibility, no fabricated semantic resolution.
- Official Dart MCP supplies language/SDK intelligence. Bullseye supplies
  architectural evidence and context.

## Goldfish: current delivery boundary

Current CLI `findings [dir]` calls mapDirectory and serializes Graph.toJson.
MCP `bullseye_findings` maps an authorized directory and returns the same JSON
as both text content and structuredContent. map/brief/query remain separate
commands/tools; findings currently exits 0 even if findings exist. BE-402 owns
opt-in severity gating. BE-403 owns protocol validation and guidance hardening.
ProjectMap now retains legacy raw PolicyDecision<Hit> and unknown policy IDs.
The graph remains syntax-only; no production conversion to canonical Finding
has been established. Existing Hit evidence strings may be absent. Do not
invent offsets, symbol identities, analysis capabilities or completeness.

OOI: the analysis result for a bounded, identified snapshot. A delivery
projection is a view of that result, never a second rule engine.

## Proposed contract

1. Keep existing command and tool names, argument defaults, exit behavior and
   legacy Graph JSON shape unchanged by default. Do not add suppressed findings
   or raw source to legacy output. Keep v1/v2 read fixtures.
2. Offer an explicitly selected, separately versioned findings-only projection
   for CLI and MCP (exact option/argument names to be reviewed). The same pure
   Dart projector accepts a snapshot/result and effective decisions; transport
   code handles encoding only. Preserve raw default vs effective severity,
   rule ID, classification, evidence capability and normalized path/range
   when genuinely available. Represent unknown location or capability
   explicitly, rather than manufacture values from a legacy line.
3. For transitional legacy Hit input, use a tagged legacy record with actual
   confidence, line and available metadata. Do not label legacy pattern findings
   semantic or fabricate Finding IDs/spans. Unknown external rule metadata is
   explicitly unavailable. Canonical Finding projection and legacy bridge are
   separate input variants.
4. File-only and workspace results distinguish unavailable workspace rules from
   zero findings. Suppression wins as defined by BE-203. Default reporting
   includes only eligible results; counts and explicit capabilities report
   omissions without leaking suppressed evidence. Any opt-in suppressed view
   requires review of exposure and trust boundaries.
5. Sort findings deterministically by normalized path, known offset (or
   legacy line), stable rule ID, then stable evidence/record tie-break. Do not
   mutate source collections or reorder the default legacy graph. Bound output
   by validated page size (proposed default 100, max 500) and include an explicit
   continuation/omission status. Page cursor must be bound to a snapshot and
   query identity; changed input invalidates it, not silently skips rows.
   Do not imply that a bounded page bounds workspace scanning cost.
6. No raw source text by default, including evidence strings which may contain
   snippets; choose minimal safe metadata and distinguish omitted evidence
   detail from unavailable evidence. Paths stay authorized and relative. No
   hidden network/model calls. MCP text and structuredContent must describe
   the same result; evaluate payload duplication without breaking clients.

## Acceptance matrix (to implement after dependencies)

| Scenario | Expected |
| --- | --- |
| CLI default and MCP default, same root | Existing Graph v2 shape and equivalent content |
| Frozen v1 graph | Read defaults for severity/confidence; round-trip v2 |
| Shuffled canonical input | Identical ordering and encoded output |
| Duplicate sort keys | Stable deterministic tie-break; no dropped findings |
| Legacy line-only hit | Explicit legacy provenance, no invented offsets |
| Suppressed / severity override | Raw input unchanged, correct effective projection |
| File-only workspace rule | Unavailable, not an empty-success claim |
| Missing semantic capability | Explicit unavailable/partial; no promotion |
| Unknown configured ID / malformed policy | Distinct states; invalid config not empty result |
| Page boundary / stale cursor | No duplicate/omitted rows; explicit invalidation |
| Oversized page request | Rejected or documented bounded response |
| Evidence contains source / secret-like text | No raw snippet in default typed output |
| Unauthorized root / symlink | Existing access controls retained; BE-403 hardens |
| Existing tool names and command exit | No compatibility regression |

## Handoff

Grok owns native BE-301/302/303 and BE-204 runtime acceptance. Confirm native
scope/severity limitations, exact diagnostic range semantics and policy reload
behavior before finalizing the shared projection. Once gates pass, implement
the pure projector first, then CLI and MCP adapters and fixtures on a dedicated
feature branch. Keep BE-402 gating and BE-403 protocol changes separate.

BE-504 (#49) will consume stable bounded findings for its release benchmark;
it is an independent evaluation harness, not a production engine dependency.
No paid inference or workflow changes are authorized here.
