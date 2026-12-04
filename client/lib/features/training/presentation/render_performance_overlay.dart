import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_scene/scene.dart';

import '../../../core/physics/fixed_step_loop.dart';
import '../../../core/rendering/render_performance.dart';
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

  @override
  void initState() {
    super.initState();
    _clock.start();
    _sampler = RenderPerformanceSampler(
      frameCount: widget.stats.frameCount,
      elapsed: _clock.elapsed,
    );
    _timer = Timer.periodic(const Duration(milliseconds: 500), (_) {
      setState(() {
        _sample = _sampler.sample(
          frameCount: widget.stats.frameCount,
          elapsed: _clock.elapsed,
          latest: widget.stats.latest,
        );
      });
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    _clock.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final sample = _sample;
    final simulation = widget.simulationLoop;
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
            'GPU time  $simulationText',
            style: gameText(size: 10),
          ),
        ),
      ),
    );
  }
}
