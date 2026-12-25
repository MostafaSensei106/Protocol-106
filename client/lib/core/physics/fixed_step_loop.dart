/// Owns simulation time; rendering reads [alpha] between completed steps.
class FixedStepLoop {
  FixedStepLoop({
    required this.fixedDelta,
    this.maxFrameDelta = .1,
    this.maxSubSteps = 12,
  }) {
    if (!fixedDelta.isFinite || fixedDelta <= 0) {
      throw ArgumentError.value(fixedDelta, 'fixedDelta');
    }
    if (!maxFrameDelta.isFinite || maxFrameDelta <= 0) {
      throw ArgumentError.value(maxFrameDelta, 'maxFrameDelta');
    }
    if (maxSubSteps <= 0) {
      throw ArgumentError.value(maxSubSteps, 'maxSubSteps');
    }
  }

  final double fixedDelta, maxFrameDelta;
  final int maxSubSteps;
  double _accumulator = 0;
  double droppedSeconds = 0;
  int totalSteps = 0;
  void Function(int microseconds)? onStepMeasured;
  final _stepWatch = Stopwatch();

  double get alpha => (_accumulator / fixedDelta).clamp(0.0, 1.0);

  int advance(double delta, void Function(double dt) fixedUpdate) {
    if (!delta.isFinite || delta <= 0) return 0;
    final accepted = delta.clamp(0.0, maxFrameDelta);
    droppedSeconds += delta - accepted;
    _accumulator += accepted;
    var steps = 0;
    while (_accumulator >= fixedDelta && steps < maxSubSteps) {
      final measure = onStepMeasured;
      if (measure == null) {
        fixedUpdate(fixedDelta);
      } else {
        _stepWatch
          ..reset()
          ..start();
        fixedUpdate(fixedDelta);
        _stepWatch.stop();
        measure(_stepWatch.elapsedMicroseconds);
      }
      _accumulator -= fixedDelta;
      steps++;
      totalSteps++;
    }
    if (_accumulator >= fixedDelta) {
      final remainder = _accumulator % fixedDelta;
      droppedSeconds += _accumulator - remainder;
      _accumulator = remainder;
    }
    return steps;
  }

  /// Discard fractional time when resuming so a pause never advances gameplay.
  void discardRemainder() => _accumulator = 0;

  void reset() {
    _accumulator = 0;
    droppedSeconds = 0;
    totalSteps = 0;
  }
}
