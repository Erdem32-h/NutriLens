enum BreathPhase { inhale, holdFull, exhale, holdEmpty }

typedef BreathStep = ({BreathPhase phase, int seconds});

/// Where a running set is at a given moment. [progress] runs 0 → 1 within
/// the phase; [round] starts at 1.
typedef BreathMoment = ({
  BreathPhase phase,
  int round,
  int secondsLeft,
  double progress,
});

/// One set: [steps] repeated [rounds] times.
class BreathingRhythm {
  final List<BreathStep> steps;
  final int rounds;

  const BreathingRhythm(this.steps, {required this.rounds});

  Duration get roundLength =>
      Duration(seconds: steps.fold(0, (sum, step) => sum + step.seconds));

  Duration get total => roundLength * rounds;

  /// Seconds of each phase, e.g. `4-7-8`.
  String get pattern => steps.map((step) => step.seconds).join('-');

  /// Null once the set is complete.
  BreathMoment? at(Duration elapsed) {
    if (elapsed >= total) return null;
    final round = elapsed.inMicroseconds ~/ roundLength.inMicroseconds;
    var left = elapsed - roundLength * round;
    for (final step in steps) {
      final length = Duration(seconds: step.seconds);
      if (left < length) {
        return (
          phase: step.phase,
          round: round + 1,
          // Counts 5, 4, 3, 2, 1 — never shows a 0.
          secondsLeft:
              ((length - left).inMicroseconds / Duration.microsecondsPerSecond)
                  .ceil(),
          progress: left.inMicroseconds / length.inMicroseconds,
        );
      }
      left -= length;
    }
    return null;
  }
}

/// Stored by name: renaming a value resets the user's last choice.
enum BreathingMethod {
  even(
    BreathingRhythm([
      (phase: BreathPhase.inhale, seconds: 5),
      (phase: BreathPhase.exhale, seconds: 5),
    ], rounds: 12),
  ),
  longExhale(
    BreathingRhythm([
      (phase: BreathPhase.inhale, seconds: 5),
      (phase: BreathPhase.exhale, seconds: 10),
    ], rounds: 8),
    easy: BreathingRhythm([
      (phase: BreathPhase.inhale, seconds: 4),
      (phase: BreathPhase.exhale, seconds: 8),
    ], rounds: 10),
  ),
  box(
    BreathingRhythm([
      (phase: BreathPhase.inhale, seconds: 5),
      (phase: BreathPhase.holdFull, seconds: 5),
      (phase: BreathPhase.exhale, seconds: 5),
      (phase: BreathPhase.holdEmpty, seconds: 5),
    ], rounds: 6),
    easy: BreathingRhythm([
      (phase: BreathPhase.inhale, seconds: 4),
      (phase: BreathPhase.holdFull, seconds: 4),
      (phase: BreathPhase.exhale, seconds: 4),
      (phase: BreathPhase.holdEmpty, seconds: 4),
    ], rounds: 8),
  ),
  fourSevenEight(
    BreathingRhythm([
      (phase: BreathPhase.inhale, seconds: 4),
      (phase: BreathPhase.holdFull, seconds: 7),
      (phase: BreathPhase.exhale, seconds: 8),
    ], rounds: 4),
  ),
  oneOneTwo(
    BreathingRhythm([
      (phase: BreathPhase.inhale, seconds: 4),
      (phase: BreathPhase.holdFull, seconds: 4),
      (phase: BreathPhase.exhale, seconds: 8),
    ], rounds: 8),
  );

  final BreathingRhythm standard;

  /// Shorter breaths for the same method, where there is a version of it.
  final BreathingRhythm? easy;

  const BreathingMethod(this.standard, {this.easy});

  BreathingRhythm rhythm({required bool easy}) =>
      easy ? this.easy ?? standard : standard;
}
