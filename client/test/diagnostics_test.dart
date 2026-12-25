import 'package:flutter_scene/scene.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:protocol106_client/core/diagnostics/frame_metrics.dart';
import 'package:protocol106_client/core/physics/fixed_step_loop.dart';

void main() {
  test(
    'nearest-rank percentiles preserve a visible tail and bound storage',
    () {
      final metric = MetricSeries(capacity: 100);
      for (var i = 1; i <= 100; i++) {
        metric.add(i);
      }
      final result = metric.summary!;
      expect(result.median, 50);
      expect(result.p95, 95);
      expect(result.p99, 99);
      metric.add(101);
      expect(metric.length, 100);
      expect(metric.summary!.median, 51);
      expect(metric.summary!.totalSamples, 101);
      for (final invalid in [double.nan, double.infinity, -1]) {
        expect(() => metric.add(invalid), throwsArgumentError);
      }
    },
  );

  test('replayed render history never invents extra frames or intervals', () {
    final metrics = FrameMetrics();
    final frames = [
      for (var i = 0; i < 3; i++)
        RenderFrameStats(frameIndex: i, timestampMicros: 1000000 + i * 20000)
          ..cpuMicros = 2000,
    ];
    for (final frame in frames) {
      metrics.recordRender(frame);
    }
    for (final frame in frames) {
      metrics.recordRender(frame);
    }
    expect(metrics.series['renderCpuMs']!.length, 3);
    expect(metrics.series['frameIntervalMs']!.length, 2);
    expect(metrics.series['frameIntervalMs']!.summary!.p99, 20);
    expect(metrics.toJson()['gpuTimeMs'], isNull);
    expect(() => metrics.requireMeasurements(), throwsStateError);
  });

  test(
    'fixed-step timing observes executed steps without changing the clock',
    () {
      final times = <int>[];
      final loop = FixedStepLoop(fixedDelta: .01)..onStepMeasured = times.add;
      var updates = 0;
      loop.advance(.035, (_) => updates++);
      expect(updates, 3);
      expect(times.length, 3);
      expect(times.every((value) => value >= 0), isTrue);
      expect(loop.alpha, closeTo(.5, 1e-8));
      loop.onStepMeasured = null;
      loop.advance(.01, (_) => updates++);
      expect(updates, 4);
      expect(times.length, 3);
    },
  );
}
