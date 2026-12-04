import 'package:flutter/widgets.dart';
import 'package:flutter_scene/scene.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:protocol106_client/core/physics/fixed_step_loop.dart';
import 'package:protocol106_client/core/rendering/render_performance.dart';
import 'package:protocol106_client/features/training/presentation/render_performance_overlay.dart';

void main() {
  RenderFrameStats frame() =>
      RenderFrameStats(frameIndex: 29, timestampMicros: 1000000)
        ..cpuMicros = 2500;

  test('FPS uses completed renders and elapsed wall time', () {
    final sampler = RenderPerformanceSampler(
      frameCount: 100,
      elapsed: Duration.zero,
    );
    final latest = frame();
    latest.counters
      ..draws = 123
      ..vertices = 456789;
    final sample = sampler.sample(
      frameCount: 130,
      elapsed: const Duration(milliseconds: 500),
      latest: latest,
    )!;
    expect(sample.framesPerSecond, 60);
    expect(sample.frameIntervalMs, closeTo(16.6667, .0001));
    expect(sample.renderCpuMs, 2.5);
    expect(sample.drawCalls, 123);
    expect(sample.vertices, 456789);

    final delayed = sampler.sample(
      frameCount: 160,
      elapsed: const Duration(milliseconds: 1250),
      latest: latest,
    )!;
    expect(delayed.framesPerSecond, 40);
    expect(delayed.frameIntervalMs, 25);
  });

  test(
    'Stalled renders show unavailable data and resume from a fresh window',
    () {
      final sampler = RenderPerformanceSampler(
        frameCount: 0,
        elapsed: Duration.zero,
      );
      expect(
        sampler.sample(
          frameCount: 0,
          elapsed: const Duration(milliseconds: 500),
          latest: null,
        ),
        isNull,
      );
      expect(
        sampler.sample(
          frameCount: 0,
          elapsed: const Duration(seconds: 1),
          latest: frame(),
        ),
        isNull,
      );
      final resumed = sampler.sample(
        frameCount: 60,
        elapsed: const Duration(milliseconds: 1500),
        latest: frame(),
      )!;
      expect(resumed.framesPerSecond, 120);
    },
  );

  test('A reset counter or empty time window never produces invalid FPS', () {
    final sampler = RenderPerformanceSampler(
      frameCount: 100,
      elapsed: Duration.zero,
    );
    expect(
      sampler.sample(frameCount: 110, elapsed: Duration.zero, latest: frame()),
      isNull,
    );
    expect(
      sampler.sample(
        frameCount: 0,
        elapsed: const Duration(milliseconds: 500),
        latest: frame(),
      ),
      isNull,
    );
  });

  testWidgets('Overlay starts without invented measurements and cleans up', (
    tester,
  ) async {
    final simulation = FixedStepLoop(fixedDelta: .05)..advance(2, (_) {});
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: RenderPerformanceOverlay(
          stats: RenderStats(),
          simulationLoop: simulation,
        ),
      ),
    );
    expect(find.textContaining('Rendered FPS  '), findsOneWidget);
    expect(find.textContaining('GPU time  '), findsOneWidget);
    expect(
      tester.widget<IgnorePointer>(find.byType(IgnorePointer)).ignoring,
      true,
    );
    expect(find.textContaining('Simulation steps  2'), findsOneWidget);
    expect(
      find.textContaining('Dropped simulation  1900.00 ms'),
      findsOneWidget,
    );
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.textContaining('Rendered FPS  '), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
    expect(tester.takeException(), isNull);
  });
}
