enum DrillPhase { idle, running, complete }

typedef DrillResult = ({int score, int shots, int hits, int targets});

/// Simulation time only: pausing or rendering fewer frames consumes no time.
final class TrainingDrill {
  TrainingDrill({this.duration = 60}) {
    if (!duration.isFinite || duration <= 0) {
      throw ArgumentError.value(duration, 'duration');
    }
  }
  final double duration;
  DrillPhase phase = DrillPhase.idle;
  double elapsed = 0;
  DrillResult? result;
  double get remaining => (duration - elapsed).clamp(0, duration);
  double get accuracy =>
      result == null || result!.shots == 0 ? 0 : result!.hits / result!.shots;

  void start() {
    elapsed = 0;
    result = null;
    phase = DrillPhase.running;
  }

  void reset() {
    elapsed = 0;
    result = null;
    phase = DrillPhase.idle;
  }

  void step(double dt, DrillResult Function() snapshot) {
    if (phase != DrillPhase.running || !dt.isFinite || dt <= 0) return;
    elapsed = (elapsed + dt).clamp(0, duration);
    if (remaining < 1e-8) {
      elapsed = duration;
      result = snapshot();
      phase = DrillPhase.complete;
    }
  }
}
