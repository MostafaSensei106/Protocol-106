import 'package:flutter_scene/scene.dart';

class RenderPerformance {
  const RenderPerformance({
    required this.framesPerSecond,
    required this.renderCpuMs,
    required this.drawCalls,
    required this.vertices,
  });

  final double framesPerSecond, renderCpuMs;
  final int drawCalls, vertices;
  double get frameIntervalMs => 1000 / framesPerSecond;
}

/// Samples completed scene renders, independently of simulation or UI ticks.
class RenderPerformanceSampler {
  RenderPerformanceSampler({required this._frameCount, required this._elapsed});

  int _frameCount;
  Duration _elapsed;

  RenderPerformance? sample({
    required int frameCount,
    required Duration elapsed,
    required RenderFrameStats? latest,
  }) {
    final frames = frameCount - _frameCount;
    final micros = (elapsed - _elapsed).inMicroseconds;
    _frameCount = frameCount;
    _elapsed = elapsed;
    if (frames <= 0 || micros <= 0 || latest == null) return null;
    return RenderPerformance(
      framesPerSecond: frames * Duration.microsecondsPerSecond / micros,
      renderCpuMs: latest.cpuMicros / 1000,
      drawCalls: latest.counters.draws,
      vertices: latest.counters.vertices,
    );
  }
}
