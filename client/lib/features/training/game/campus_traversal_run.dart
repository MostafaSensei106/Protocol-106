import 'package:vector_math/vector_math.dart';

/// A physical checkpoint course: passing beside/below a deck does not count.
class CampusTraversalRun {
  static final start = Vector3(-8, 0, 65);
  static final checkpoints = [
    Vector3(-8, 2.4, 74),
    Vector3(.4, 2.4, 75),
    Vector3(.4, 2.4, 87),
    Vector3(-5, 2.4, 95),
    Vector3(-8, 0, 108),
  ];
  int completed = 0;
  double elapsed = 0;
  double? result, best;
  bool running = false, _atStart = false;
  bool _near(Vector3 a, Vector3 b) =>
      (a.x - b.x) * (a.x - b.x) + (a.z - b.z) * (a.z - b.z) < 3.24 &&
      (a.y - b.y).abs() < .45;
  void step(Vector3 feet, double dt) {
    final atStart = _near(feet, start);
    if (atStart && !_atStart) {
      completed = 0;
      elapsed = 0;
      result = null;
      running = true;
    }
    _atStart = atStart;
    if (!running || !dt.isFinite || dt <= 0) return;
    elapsed += dt;
    if (_near(feet, checkpoints[completed])) {
      completed++;
      if (completed == checkpoints.length) {
        running = false;
        result = elapsed;
        if (best == null || elapsed < best!) best = elapsed;
      }
    }
  }

  void reset() {
    completed = 0;
    elapsed = 0;
    result = null;
    running = false;
    _atStart = false;
  }
}
