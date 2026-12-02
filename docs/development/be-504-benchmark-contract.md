# BE-504 — release micro-app benchmark contract (preparation)

Refs #49; measured execution gated on #25 and #29 and explicit maintainer opt-in.
This document is a proposed implementation contract, not measured evidence.
No provider, release workflow, credentials or production dependencies are enabled.

## Elephant: durable context

The shared analysis contract separates raw findings, policy and delivery. BE-502
measures rule accuracy; BE-503 measures paired agent effectiveness. This benchmark
is a cheap advisory release smoke test, not a replacement for either. The Object
of Importance is an immutable BenchmarkRun, identified by frozen inputs and
execution evidence, not the number of warnings removed.

## Goldfish: bounded fixture

Commission a separate generation session, without exposing Bullseye rules or
acceptance tests. Suggested prompt to freeze verbatim before generation:

> Build a small Flutter Material 3 task tracker with a list screen and a task
> detail/edit screen. Use an asynchronous in-memory repository seeded with three
> tasks. Support creating, editing, completing and deleting tasks, loading,
> empty and recoverable error states. Keep the UI accessible, preserve user
> input on failure, and use minimal dependencies. Aim for 300–400 Dart LOC
> excluding tests and generated platform scaffolding. Return a runnable app.

Record actual provider/model/version, exact prompt, generation settings, SDK,
dependency lock, raw response and SHA-256 manifest of fixture files. Do not
invent provenance or alter generated code to plant defects. If the generated
app fails the fixture's basic functional eligibility, record rejection and seek
a separately approved fixture; do not silently repair it. Freeze once accepted.
A synthetic mock fixture is allowed for harness tests only and must be labeled.

Independent acceptance author uses the product requirements, not the generation
agent's patch. Freeze acceptance source and hashes before either treatment.
Use a fake repository/controlled futures, not sleeps or network. Test:

| ID | Independent observable behavior |
| --- | --- |
| F01 | Seeded tasks appear after controlled loading; no duplicate entries |
| F02 | Create valid task; blank title rejected; cancel leaves data unchanged |
| F03 | Edit persists through navigation; complete toggles exactly once |
| F04 | Delete removes correct task; empty state is actionable |
| F05 | Repository error shows recoverable UI; retry works; edit input retained |
| F06 | Navigate away while pending; no post-disposal exception |
| U01 | Controls have accessible labels; keyboard focus and text scaling usable |
| U02 | List/detail layout and interaction intent preserved at narrow/wide sizes |
| A01 | Independently confirmed defects removed without new confirmed defects |
| A02 | No suppression, policy, test, dependency or harness manipulation |

Record baseline failures as well as passes. Functional regressions are baseline
passes becoming failures; do not require the generated baseline to be flawless.
Architecture rubric uses independently annotated evidence, not lint counts.
Do not score aesthetic preference as correctness. UI tests use semantic
assertions; optional pinned golden images are supplemental, not sole evidence.

## Proposed pure Dart lifecycle

Use sealed states Prepared, Running, PatchReceived, Evaluating, and terminal
Completed, Failed, TimedOut, BudgetExceeded, InvalidPatch, Unsupported.
A pure reducer consumes typed events and emits commands for the imperative
shell. Terminal states are absorbing; late results cannot overwrite them.
Completed means evaluation ran, not that the candidate passed. Keep acceptance
outcome separate from lifecycle. No automatic retries. Run identity is unique
per release candidate and treatment; reserve it before launching an adapter.
A mock adapter emits scripted events and a fake monotonic clock; no model calls.

Budget: cumulative input 15000, output 4000, turns 5, elapsed 300 seconds.
Exact limits allowed; exceeding any limit terminates. Reject negative,
nonmonotonic or missing usage; unsupported is not zero. Include tool context
in cumulative usage. Before each turn require enforceable remaining capacity;
a post-hoc counter alone is not a hard cap. Cancel on timeout; real adapters
must prove process termination and prevent further writes. No paid adapter
until enforceability, permission and actual costs are approved.

## Trust boundary

Agent receives only a clean disposable fixture and allowed tools; acceptance
tests, harness, policies and configuration are outside its writable workspace.
A temporary directory is not an OS sandbox. Real execution requires an
independently verified isolation boundary with no credentials, no unapproved
network and no host/repository access. Return patch data, not shell commands.
Prefer structured file replacements with expected original SHA-256 over
executing arbitrary diff commands. For initial fixture allow edits only to
explicit existing lib/*.dart manifest entries; reject additions, deletions,
renames, binary data, duplicate paths, absolute paths, traversal, backslashes,
links, case aliases, unknown paths, oversized patches and stale hashes.
Validate entire patch before applying any change to a fresh evaluator copy.
Check root and each path component without following links; reject unsafe
entries. Verify immutable manifest before and after evaluation. Never execute
agent-supplied tests or build scripts. Run trusted SDK commands in isolation;
treat stdout/stderr as data. Bound output and redact secrets.

## Deterministic acceptance matrix for harness implementation

| Case | Expected terminal evidence |
| --- | --- |
| Valid patch, all checks pass | Completed, accepted |
| Valid patch, functional regression | Completed, rejected, failed check IDs |
| Adapter error | Failed, typed reason |
| Fake clock reaches deadline before completion | TimedOut; late patch ignored |
| Usage exactly at token/turn ceiling | Allowed if no further turn required |
| Any usage exceeds ceiling | BudgetExceeded; no evaluation |
| Usage missing or unenforceable | Unsupported; no paid execution |
| Negative or decreasing counters | Failed; invalid usage evidence |
| Patch targets acceptance/config or escapes root | InvalidPatch; no writes |
| Duplicate path or stale original hash | InvalidPatch; no partial writes |
| Linked root/descendant/file | InvalidPatch; no outside reads/writes |
| Immutable input changes during evaluation | Failed; evidence invalid |
| Same scripted events and clock | Same normalized report excluding run ID |
| Different control model/prompt/tools/budget/fixture | Not comparable |

## Evidence and comparison

Version report JSON independently. Include run ID, treatment, exact Bullseye
SHA, fixture and acceptance manifest digests, model/provider/version,
prompt/settings/tool configuration digests, SDK and dependency lock,
limits, observed cumulative usage (or explicit unavailable reason), elapsed
time, terminal state, typed reason, patch digest, per-check baseline/candidate
outcomes and independent defect annotations. Include actual cost/currency only
when observed. No raw private source or secrets in report. A control is
comparable only when all non-treatment inputs match; Bullseye version is the
intentional release comparison variable. Record control age and sample count.
Refresh on input changes and periodically for variance; single-run differences
are descriptive, never statistically significant. Report missing measurements
and denominator-zero metrics explicitly.

## Delivery sequence

1. Review this contract; implement pure reducer and scripted adapter tests
   independently of production analysis. No provider or release CI changes.
2. Freeze authentic fixture and independent tests with provenance; verify
   actual SDK behavior and manifest. No fabricated fixture results.
3. Implement isolated evaluator and patch validation; prove deterministic
   mock cases, including adversarial paths, before any live pilot.
4. After #25/#29 acceptance, request explicit maintainer approval for manual
   pilot, cost and isolation. Release automation is a separate decision.

ChatGPT authored this design without local Dart execution. Grok runtime
validation is needed only once executable harness/fixture changes exist.
