import 'package:test/test.dart';

import '../../tool/benchmark/lifecycle.dart';

const run = BenchmarkRun(
  id: 'synthetic-run',
  treatment: Treatment.assisted,
  bullseyeSha: 'synthetic-sha',
  fixtureDigest: 'synthetic-fixture',
);
const patch = CandidatePatch('synthetic patch data');

Prepared prepared([RunBudget budget = const RunBudget()]) =>
    Prepared(run, budget);

Transition start([RunBudget budget = const RunBudget()]) =>
    reduce(prepared(budget), const RunReserved(enforceableLimits: true));

/// Scripted fake adapter/clock. No provider, filesystem or SDK invocation.
List<Transition> script(
  Iterable<BenchmarkEvent> events, [
  RunBudget budget = const RunBudget(),
]) {
  var state = prepared(budget) as BenchmarkState;
  final trace = <Transition>[];
  for (final event in events) {
    final next = reduce(state, event);
    trace.add(next);
    state = next.state;
  }
  return trace;
}

const reserve = RunReserved(enforceableLimits: true);
const returned = TurnFinished(100, Usage(100, 50, 1), PatchReturned(patch));

void main() {
  test('reservation and remaining capacity are explicit', () {
    final first = start();
    expect(first.state, isA<Running>());
    final command = first.commands.single as RunTurn;
    expect(command.remainingInput, 15000);
    expect(command.remainingOutput, 4000);
    expect(command.remainingTurns, 5);
    expect(command.remainingMs, 300000);
    final next = reduce(
      first.state,
      const TurnFinished(500, Usage(200, 100, 1), ContinueTurn()),
    );
    final remaining = next.commands.single as RunTurn;
    expect(remaining.remainingInput, 14800);
    expect(remaining.remainingTurns, 4);
    expect(remaining.remainingMs, 299500);
    expect(() => next.commands.clear(), throwsUnsupportedError);
  });

  test('patch is validated before evaluation; acceptance is independent', () {
    final trace = script([
      reserve,
      returned,
      const PatchValidated(200),
      const EvaluationFinished(300, Accepted()),
    ]);
    expect(trace[1].state, isA<PatchReceived>());
    expect(trace[1].commands.single, isA<ValidatePatch>());
    expect(trace[2].state, isA<Evaluating>());
    expect(trace[2].commands.single, isA<EvaluatePatch>());
    expect((trace.last.state as Completed).acceptance, isA<Accepted>());
    expect(trace.last.commands, isEmpty);
    final ids = ['F03'];
    final rejection = Rejected(ids);
    ids.clear();
    final rejected =
        script([
              reserve,
              returned,
              const PatchValidated(200),
              EvaluationFinished(300, rejection),
            ]).last.state
            as Completed;
    expect((rejected.acceptance as Rejected).failedCheckIds, ['F03']);
    expect(() => Rejected([]), throwsArgumentError);
  });

  test('adapter/evaluator failure and immutable input change cancel', () {
    final cases = [
      ([reserve, const AdapterFailed(10)], FailureReason.adapterFailure),
      (
        [
          reserve,
          returned,
          const PatchValidated(200),
          const EvaluationFailed(201),
        ],
        FailureReason.evaluatorFailure,
      ),
      (
        [
          reserve,
          returned,
          const PatchValidated(200),
          const ImmutableInputChanged(201),
        ],
        FailureReason.immutableInputChanged,
      ),
    ];
    for (final (events, reason) in cases) {
      final end = script(events).last;
      expect((end.state as Failed).reason, reason);
      expect(end.commands.single, isA<CancelRun>());
    }
  });

  test('deadline is inclusive and late events are absorbed', () {
    final trace = script([
      reserve,
      const ClockAdvanced(300000),
      returned,
      const EvaluationFinished(300001, Accepted()),
    ]);
    final timedOut = trace[1];
    expect(timedOut.state, isA<TimedOut>());
    expect(timedOut.commands.single, isA<CancelRun>());
    for (final late in trace.skip(2)) {
      expect(identical(late.state, timedOut.state), isTrue);
      expect(late.commands, isEmpty);
    }
    expect(
      script([
        reserve,
        returned,
        const PatchValidated(200),
        const EvaluationFinished(300000, Accepted()),
      ]).last.state,
      isA<TimedOut>(),
    );
  });

  test('exact token and turn caps allow final patch, not another turn', () {
    const budget = RunBudget(inputTokens: 10, outputTokens: 5, turns: 1);
    final exact = script([
      reserve,
      const TurnFinished(1, Usage(10, 5, 1), PatchReturned(patch)),
    ], budget).last;
    expect(exact.state, isA<PatchReceived>());
    final continuation = script([
      reserve,
      const TurnFinished(1, Usage(10, 5, 1), ContinueTurn()),
    ], budget).last;
    expect(continuation.state, isA<BudgetExceeded>());
    expect(continuation.commands.single, isA<CancelRun>());
  });

  test('over-budget usage is retained and never evaluated', () {
    for (final usage in [const Usage(15001, 1, 1), const Usage(1, 4001, 1)]) {
      final end = script([
        reserve,
        TurnFinished(1, usage, const PatchReturned(patch)),
      ]).last;
      expect(end.state, isA<BudgetExceeded>());
      expect(end.state.progress.usage, same(usage));
      expect(end.commands.single, isA<CancelRun>());
    }
  });

  test('missing measurement or unenforceable limits are unsupported', () {
    final unsupported = reduce(
      prepared(),
      const RunReserved(enforceableLimits: false),
    );
    expect(
      (unsupported.state as Unsupported).reason,
      UnsupportedReason.unenforceableLimits,
    );
    expect(unsupported.commands, isEmpty);
    final missing = script([
      reserve,
      const TurnFinished(1, null, PatchReturned(patch)),
    ]).last;
    expect(
      (missing.state as Unsupported).reason,
      UnsupportedReason.missingUsage,
    );
    expect(missing.commands.single, isA<CancelRun>());
  });

  test(
    'negative/decreasing counters, turn jumps, backwards clock fail closed',
    () {
      for (final usage in [const Usage(-1, 0, 1), const Usage(0, 0, 2)]) {
        final end = script([
          reserve,
          TurnFinished(1, usage, const ContinueTurn()),
        ]).last;
        expect((end.state as Failed).reason, FailureReason.invalidUsage);
      }
      final decreasing = script([
        reserve,
        const TurnFinished(10, Usage(10, 10, 1), ContinueTurn()),
        const TurnFinished(11, Usage(9, 10, 2), ContinueTurn()),
      ]).last;
      expect((decreasing.state as Failed).reason, FailureReason.invalidUsage);
      final backwards = script([
        reserve,
        const ClockAdvanced(10),
        const ClockAdvanced(9),
      ]).last;
      expect((backwards.state as Failed).reason, FailureReason.invalidClock);
    },
  );

  test(
    'rejected patch never emits evaluation and late validation is ignored',
    () {
      for (final reason in PatchRejection.values) {
        final trace = script([
          reserve,
          returned,
          PatchRejected(200, reason),
          const PatchValidated(201),
        ]);
        expect((trace[2].state as InvalidPatch).reason, reason);
        expect(trace[2].commands.single, isA<CancelRun>());
        expect(trace.last.state, same(trace[2].state));
        expect(trace.last.commands, isEmpty);
      }
    },
  );

  test('no reservation or out-of-order events cannot launch work', () {
    final denied = reduce(prepared(), const ReservationDenied());
    expect((denied.state as Failed).reason, FailureReason.reservationDenied);
    expect(denied.commands, isEmpty);
    final invalid = start(const RunBudget(turns: 0));
    expect((invalid.state as Failed).reason, FailureReason.invalidBudget);
    final early = reduce(start().state, const PatchValidated(1));
    expect((early.state as Failed).reason, FailureReason.unexpectedEvent);
    expect(early.commands.single, isA<CancelRun>());
  });

  test('identical scripts yield equivalent normalized lifecycle traces', () {
    final events = [
      reserve,
      returned,
      const PatchValidated(200),
      const EvaluationFinished(300, Accepted()),
    ];
    Object normalize(List<Transition> trace) => [
      for (final step in trace)
        [
          step.state.runtimeType,
          step.state.progress.elapsedMs,
          step.state.progress.usage.inputTokens,
          step.state.progress.usage.outputTokens,
          step.state.progress.usage.turns,
          step.commands.map((c) => c.runtimeType).toList(),
        ],
    ];
    expect(normalize(script(events)), normalize(script(events)));
  });
}
