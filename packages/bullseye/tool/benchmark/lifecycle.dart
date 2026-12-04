/// Deterministic BE-504 control plane. No I/O, clocks, providers or retries.
/// Events come from a trusted shell; agent output is data, never a command.
library;

enum Treatment { assisted, control }

final class BenchmarkRun {
  final String id;
  final Treatment treatment;
  final String bullseyeSha;
  final String fixtureDigest;

  const BenchmarkRun({
    required this.id,
    required this.treatment,
    required this.bullseyeSha,
    required this.fixtureDigest,
  });
}

final class Usage {
  final int inputTokens;
  final int outputTokens;
  final int turns;

  const Usage(this.inputTokens, this.outputTokens, this.turns);
  static const zero = Usage(0, 0, 0);

  bool get nonnegative => inputTokens >= 0 && outputTokens >= 0 && turns >= 0;

  bool follows(Usage prior) =>
      nonnegative &&
      inputTokens >= prior.inputTokens &&
      outputTokens >= prior.outputTokens &&
      turns == prior.turns + 1;
}

final class RunBudget {
  final int inputTokens;
  final int outputTokens;
  final int turns;
  final int elapsedMs;

  const RunBudget({
    this.inputTokens = 15000,
    this.outputTokens = 4000,
    this.turns = 5,
    this.elapsedMs = 300000,
  });

  bool get valid =>
      inputTokens > 0 && outputTokens > 0 && turns > 0 && elapsedMs > 0;

  bool exceededBy(Usage usage) =>
      usage.inputTokens > inputTokens ||
      usage.outputTokens > outputTokens ||
      usage.turns > turns;
}

final class RunProgress {
  final BenchmarkRun run;
  final RunBudget budget;
  final Usage usage;
  final int elapsedMs;

  const RunProgress(this.run, this.budget, this.usage, this.elapsedMs);

  RunProgress at(int time, [Usage? observed]) =>
      RunProgress(run, budget, observed ?? usage, time);
}

/// Opaque candidate data: the shell must validate before applying any patch.
/// A digest is not evidence that the patch has been validated.
final class CandidatePatch {
  final String data;
  const CandidatePatch(this.data);
}

sealed class Acceptance {
  const Acceptance();
}

final class Accepted extends Acceptance {
  const Accepted();
}

final class Rejected extends Acceptance {
  final List<String> failedCheckIds;
  Rejected(Iterable<String> ids)
    : failedCheckIds = List.unmodifiable(ids) {
    if (failedCheckIds.isEmpty) {
      throw ArgumentError('Rejection requires a failed check ID.');
    }
  }
}

sealed class BenchmarkState {
  final RunProgress progress;
  const BenchmarkState._(this.progress);
}

final class Prepared extends BenchmarkState {
  Prepared(BenchmarkRun run, RunBudget budget)
    : super._(RunProgress(run, budget, Usage.zero, 0));
}

final class Running extends BenchmarkState {
  const Running._(RunProgress progress) : super._(progress);
}

final class PatchReceived extends BenchmarkState {
  final CandidatePatch patch;
  const PatchReceived._(RunProgress progress, this.patch) : super._(progress);
}

final class Evaluating extends BenchmarkState {
  final CandidatePatch patch;
  const Evaluating._(RunProgress progress, this.patch) : super._(progress);
}

sealed class Terminal extends BenchmarkState {
  const Terminal._(RunProgress progress) : super._(progress);
}

final class Completed extends Terminal {
  final Acceptance acceptance;
  const Completed._(RunProgress progress, this.acceptance) : super._(progress);
}

enum FailureReason {
  invalidBudget,
  reservationDenied,
  invalidClock,
  invalidUsage,
  unexpectedEvent,
  adapterFailure,
  evaluatorFailure,
  immutableInputChanged,
}

final class Failed extends Terminal {
  final FailureReason reason;
  const Failed._(RunProgress progress, this.reason) : super._(progress);
}

final class TimedOut extends Terminal {
  const TimedOut._(RunProgress progress) : super._(progress);
}

final class BudgetExceeded extends Terminal {
  const BudgetExceeded._(RunProgress progress) : super._(progress);
}

enum PatchRejection { forbiddenPath, staleHash, duplicatePath, unsafeEntry, oversized, malformed }

final class InvalidPatch extends Terminal {
  final PatchRejection reason;
  const InvalidPatch._(RunProgress progress, this.reason) : super._(progress);
}

enum UnsupportedReason { unenforceableLimits, missingUsage }

final class Unsupported extends Terminal {
  final UnsupportedReason reason;
  const Unsupported._(RunProgress progress, this.reason) : super._(progress);
}

sealed class BenchmarkEvent {
  final int elapsedMs;
  const BenchmarkEvent(this.elapsedMs);
}

/// The trusted shell has already reserved the run ID. This event is not a
/// reservation mechanism. No real adapter is included in this slice.
final class RunReserved extends BenchmarkEvent {
  final bool enforceableLimits;
  const RunReserved({required this.enforceableLimits}) : super(0);
}

final class ReservationDenied extends BenchmarkEvent {
  const ReservationDenied() : super(0);
}

final class ClockAdvanced extends BenchmarkEvent {
  const ClockAdvanced(super.elapsedMs);
}

sealed class TurnOutcome {
  const TurnOutcome();
}

final class ContinueTurn extends TurnOutcome {
  const ContinueTurn();
}

final class PatchReturned extends TurnOutcome {
  final CandidatePatch patch;
  const PatchReturned(this.patch);
}

final class TurnFinished extends BenchmarkEvent {
  /// Null means unavailable, never zero. Includes tool context.
  final Usage? cumulativeUsage;
  final TurnOutcome outcome;
  const TurnFinished(super.elapsedMs, this.cumulativeUsage, this.outcome);
}

final class AdapterFailed extends BenchmarkEvent {
  const AdapterFailed(super.elapsedMs);
}

/// Only the independent validator may emit this event after checking the
/// entire patch. No filesystem operations take place in this reducer.
final class PatchValidated extends BenchmarkEvent {
  const PatchValidated(super.elapsedMs);
}

final class PatchRejected extends BenchmarkEvent {
  final PatchRejection reason;
  const PatchRejected(super.elapsedMs, this.reason);
}

final class EvaluationFinished extends BenchmarkEvent {
  final Acceptance acceptance;
  const EvaluationFinished(super.elapsedMs, this.acceptance);
}

final class EvaluationFailed extends BenchmarkEvent {
  const EvaluationFailed(super.elapsedMs);
}

final class ImmutableInputChanged extends BenchmarkEvent {
  const ImmutableInputChanged(super.elapsedMs);
}

sealed class BenchmarkCommand {
  const BenchmarkCommand();
}

/// Remaining limits, not a grant to exceed them. The shell must enforce them
/// before launching each turn.
final class RunTurn extends BenchmarkCommand {
  final int remainingInput;
  final int remainingOutput;
  final int remainingTurns;
  final int remainingMs;

  RunTurn._(RunProgress p)
    : remainingInput = p.budget.inputTokens - p.usage.inputTokens,
      remainingOutput = p.budget.outputTokens - p.usage.outputTokens,
      remainingTurns = p.budget.turns - p.usage.turns,
      remainingMs = p.budget.elapsedMs - p.elapsedMs;
}

final class ValidatePatch extends BenchmarkCommand {
  final CandidatePatch patch;
  const ValidatePatch(this.patch);
}

final class EvaluatePatch extends BenchmarkCommand {
  final CandidatePatch patch;
  const EvaluatePatch(this.patch);
}

final class CancelRun extends BenchmarkCommand {
  const CancelRun();
}

typedef Transition = ({
  BenchmarkState state,
  List<BenchmarkCommand> commands,
});

Transition _step(BenchmarkState state, [List<BenchmarkCommand> commands = const []]) =>
    (state: state, commands: List.unmodifiable(commands));

Transition _stop(Terminal state) => _step(state, const [CancelRun()]);

Transition _nextTurn(RunProgress p) {
  final command = RunTurn._(p);
  if (command.remainingInput <= 0 ||
      command.remainingOutput <= 0 ||
      command.remainingTurns <= 0) {
    return _stop(BudgetExceeded._(p));
  }
  return _step(Running._(p), [command]);
}

/// Pure, deterministic transition. Terminal states absorb every late event.
/// Deadline takes precedence at elapsed >= limit (including evaluation).
Transition reduce(BenchmarkState state, BenchmarkEvent event) {
  if (state is Terminal) return _step(state);
  final previous = state.progress;
  if (!previous.budget.valid) {
    return _step(Failed._(previous, FailureReason.invalidBudget));
  }
  if (event.elapsedMs < previous.elapsedMs || event.elapsedMs < 0) {
    return _stop(Failed._(previous, FailureReason.invalidClock));
  }
  final p = previous.at(event.elapsedMs);
  if (p.elapsedMs >= p.budget.elapsedMs) return _stop(TimedOut._(p));

  if (state is Prepared) {
    if (event is ReservationDenied) {
      return _step(Failed._(p, FailureReason.reservationDenied));
    }
    if (event is RunReserved) {
      if (!event.enforceableLimits) {
        return _step(Unsupported._(p, UnsupportedReason.unenforceableLimits));
      }
      return _nextTurn(p);
    }
    return _step(Failed._(p, FailureReason.unexpectedEvent));
  }

  if (event is ImmutableInputChanged) {
    return _stop(Failed._(p, FailureReason.immutableInputChanged));
  }

  if (event is ClockAdvanced) {
    return switch (state) {
      Running() => _step(Running._(p)),
      PatchReceived(:final patch) => _step(PatchReceived._(p, patch)),
      Evaluating(:final patch) => _step(Evaluating._(p, patch)),
      _ => _stop(Failed._(p, FailureReason.unexpectedEvent)),
    };
  }

  if (state is Running) {
    if (event is AdapterFailed) {
      return _stop(Failed._(p, FailureReason.adapterFailure));
    }
    if (event is TurnFinished) {
      final usage = event.cumulativeUsage;
      if (usage == null) {
        return _stop(Unsupported._(p, UnsupportedReason.missingUsage));
      }
      if (!usage.follows(previous.usage)) {
        return _stop(Failed._(p, FailureReason.invalidUsage));
      }
      final observed = p.at(p.elapsedMs, usage);
      if (observed.budget.exceededBy(usage)) {
        return _stop(BudgetExceeded._(observed));
      }
      return switch (event.outcome) {
        ContinueTurn() => _nextTurn(observed),
        PatchReturned(:final patch) =>
          _step(PatchReceived._(observed, patch), [ValidatePatch(patch)]),
      };
    }
  }

  if (state is PatchReceived) {
    if (event is PatchRejected) return _stop(InvalidPatch._(p, event.reason));
    if (event is PatchValidated) {
      return _step(Evaluating._(p, state.patch), [EvaluatePatch(state.patch)]);
    }
  }

  if (state is Evaluating) {
    if (event is EvaluationFinished) {
      return _step(Completed._(p, event.acceptance));
    }
    if (event is EvaluationFailed) {
      return _stop(Failed._(p, FailureReason.evaluatorFailure));
    }
  }

  return _stop(Failed._(p, FailureReason.unexpectedEvent));
}
