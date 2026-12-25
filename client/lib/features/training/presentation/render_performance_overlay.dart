import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_scene/scene.dart';

import '../../../core/physics/fixed_step_loop.dart';
import '../../../core/rendering/render_performance.dart';
import '../../../core/diagnostics/frame_metrics.dart';
import '../../../widgets/game_button.dart';

class RenderPerformanceOverlay extends StatefulWidget {
  const RenderPerformanceOverlay({
    super.key,
    required this.stats,
    this.simulationLoop,
  });

  final RenderStats stats;
  final FixedStepLoop? simulationLoop;

  @override
  State<RenderPerformanceOverlay> createState() =>
      _RenderPerformanceOverlayState();
}

class _RenderPerformanceOverlayState extends State<RenderPerformanceOverlay> {
  final _clock = Stopwatch();
  late final RenderPerformanceSampler _sampler;
  late final Timer _timer;
  RenderPerformance? _sample;
  FrameMetrics _metrics = FrameMetrics(capacity: 600);
  void Function(int)? _previousStepListener;
  void Function(int)? _stepListener;

  @override
  void initState() {
    super.initState();
    _clock.start();
    SchedulerBinding.instance.addTimingsCallback(_onTimings);
    _attachSimulation();
    _sampler = RenderPerformanceSampler(
      frameCount: widget.stats.frameCount,
      elapsed: _clock.elapsed,
    );
    _timer = Timer.periodic(const Duration(milliseconds: 500), (_) {
      setState(() {
        for (final frame in widget.stats.history) {
          _metrics.recordRender(frame);
        }
        _sample = _sampler.sample(
          frameCount: widget.stats.frameCount,
          elapsed: _clock.elapsed,
          latest: widget.stats.latest,
        );
      });
    });
  }

  void _onTimings(List<FrameTiming> timings) {
    for (final timing in timings) {
      _metrics.series['flutterUiMs']!.add(
        timing.buildDuration.inMicroseconds / 1000,
      );
      _metrics.series['flutterRasterMs']!.add(
        timing.rasterDuration.inMicroseconds / 1000,
      );
    }
  }

  void _attachSimulation() {
    final loop = widget.simulationLoop;
    if (loop == null) return;
    _previousStepListener = loop.onStepMeasured;
    _stepListener = (micros) {
      _previousStepListener?.call(micros);
      _metrics.series['simulationTickMs']!.add(micros / 1000);
    };
    loop.onStepMeasured = _stepListener;
  }

  void _detachSimulation(FixedStepLoop? loop) {
    if (loop != null && identical(loop.onStepMeasured, _stepListener)) {
      loop.onStepMeasured = _previousStepListener;
    }
  }

  @override
  void didUpdateWidget(covariant RenderPerformanceOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.stats, widget.stats) ||
        !identical(oldWidget.simulationLoop, widget.simulationLoop)) {
      _detachSimulation(oldWidget.simulationLoop);
      _metrics = FrameMetrics(capacity: 600);
      _attachSimulation();
    }
  }

  @override
  void dispose() {
    _timer.cancel();
    SchedulerBinding.instance.removeTimingsCallback(_onTimings);
    _detachSimulation(widget.simulationLoop);
    _clock.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final sample = _sample;
    final simulation = widget.simulationLoop;
    String metric(String key) {
      final value = _metrics.series[key]!.summary;
      return value == null
          ? 'unavailable'
          : '${value.median.toStringAsFixed(2)} / ${value.p95.toStringAsFixed(2)} / ${value.p99.toStringAsFixed(2)}';
    }

    final simulationText = simulation == null
        ? ''
        : '\nSimulation steps  ${simulation.totalSteps}\n'
              'Dropped simulation  ${(simulation.droppedSeconds * 1000).toStringAsFixed(2)} ms';
    return IgnorePointer(
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: const Color(0xcc101813),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Text(
            'SCENE PERFORMANCE\n'
            'Rendered FPS  ${sample?.framesPerSecond.toStringAsFixed(0) ?? ''}\n'
            'Frame interval  ${sample?.frameIntervalMs.toStringAsFixed(2) ?? ''} ms\n'
            'Render CPU  ${sample?.renderCpuMs.toStringAsFixed(2) ?? ''} ms\n'
            'Draw calls  ${sample?.drawCalls ?? ''}\n'
            'Vertices / indices  ${sample?.vertices ?? ''}\n'
            'Frame median / p95 / p99  ${metric('frameIntervalMs')} ms\n'
            'Flutter UI median / p95 / p99  ${metric('flutterUiMs')} ms\n'
            'Flutter raster median / p95 / p99  ${metric('flutterRasterMs')} ms\n'
            'Simulation tick median / p95 / p99  ${metric('simulationTickMs')} ms\n'
            'GPU time  unavailable$simulationText',
            style: gameText(size: 10),
          ),
        ),
      ),
    );
  }
}
