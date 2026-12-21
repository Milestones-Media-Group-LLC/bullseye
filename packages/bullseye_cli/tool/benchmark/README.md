# Deterministic benchmark lifecycle

Refs #49 and the merged [BE-504 contract](../../../../docs/development/be-504-benchmark-contract.md).

This is an isolated pure Dart control-plane slice. It is not a live benchmark.
The reducer accepts trusted shell events, tracks cumulative observed usage and
monotonic elapsed time, and emits explicit commands with remaining capacity.
Terminal states are absorbing. A completed run may have rejected acceptance.

Run from packages/bullseye_cli:

```sh
dart analyze tool/benchmark test/benchmark
dart test test/benchmark/lifecycle_test.dart
```

The scripted test adapter uses synthetic patch data and fake elapsed times.
It does not enforce actual provider limits, reserve persistent IDs, validate
filesystem paths, execute patches, or evaluate real applications. Those are
separate shell/evaluator slices. In particular PatchValidated is a trusted
boundary event, not proof of a real validator in this commit.

The reducer treats the deadline as exclusive: an event at the deadline is
timed out. Exact token and turn ceilings can finish with a patch, but cannot
launch another turn. Missing usage is unsupported; the progress retains only
previously observed counters, not a fabricated total. No automatic retry.

No model provider, paid calls, release automation, production dependency,
or measured benchmark results are introduced. Full report serialization,
persistent reservation, immutable fixture provenance, real patch validation
and independent scoring remain pending.
