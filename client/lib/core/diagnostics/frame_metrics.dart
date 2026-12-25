import 'dart:math' as math;

import 'package:flutter_scene/scene.dart';

/// A bounded sample window. Percentiles use nearest rank, including the tail.
class MetricSeries {
  MetricSeries({this.capacity = 20000}) : assert(capacity > 0);
  final int capacity;
  final _values = <double>[];
  int _cursor = 0;
  int totalSamples = 0;
  int get length => _values.length;

  void add(num value) {
    final sample = value.toDouble();
    if (!sample.isFinite || sample < 0) {
      throw ArgumentError.value(
        value,
        'sample',
        'must be finite and nonnegative',
      );
    }
    totalSamples++;
    if (_values.length < capacity) {
      _values.add(sample);
    } else {
      _values[_cursor] = sample;
      _cursor = (_cursor + 1) % capacity;
    }
  }

  MetricSummary? get summary {
    if (_values.isEmpty) return null;
    final sorted = List<double>.of(_values)..sort();
    double percentile(double p) =>
        sorted[math.max(0, (sorted.length * p).ceil() - 1)];
    return MetricSummary(
      count: sorted.length,
      totalSamples: totalSamples,
      mean: sorted.reduce((a, b) => a + b) / sorted.length,
      median: percentile(.5),
      p95: percentile(.95),
      p99: percentile(.99),
      max: sorted.last,
    );
  }
}

class MetricSummary {
  const MetricSummary({
    required this.count,
    required this.totalSamples,
    required this.mean,
    required this.median,
    required this.p95,
    required this.p99,
    required this.max,
  });
  final int count, totalSamples;
  final double mean, median, p95, p99, max;
  Map<String, Object> toJson() => {
    'count': count,
    'totalSamples': totalSamples,
    'mean': mean,
    'median': median,
    'p95': p95,
    'p99': p99,
    'max': max,
  };
}

/// Collects completed renders once, rather than resampling the last frame.
class FrameMetrics {
  FrameMetrics({int capacity = 20000})
    : series = {
        for (final name in [
          'frameIntervalMs',
          'renderCpuMs',
          'sceneUpdateMs',
          'simulationTickMs',
          'simulationStepsPerFrame',
          'flutterUiMs',
          'flutterRasterMs',
          'drawCalls',
          'vertices',
        ])
          name: MetricSeries(capacity: capacity),
      };
  final Map<String, MetricSeries> series;
  int? _lastFrame, _lastTimestamp;
  int shaderPipelineGrowth = 0;
  int? _pipelineCount;

  void recordRender(RenderFrameStats frame) {
    if (_lastFrame != null && frame.frameIndex <= _lastFrame!) return;
    final previous = _lastTimestamp;
    if (previous != null && frame.timestampMicros > previous) {
      series['frameIntervalMs']!.add((frame.timestampMicros - previous) / 1000);
    }
    series['renderCpuMs']!.add(frame.cpuMicros / 1000);
    series['drawCalls']!.add(frame.counters.draws);
    series['vertices']!.add(frame.counters.vertices);
    if (_pipelineCount != null) {
      shaderPipelineGrowth += math.max(
        0,
        frame.pipelineCacheSize - _pipelineCount!,
      );
    }
    _pipelineCount = frame.pipelineCacheSize;
    _lastTimestamp = frame.timestampMicros;
    _lastFrame = frame.frameIndex;
  }

  Map<String, Object?> toJson() => {
    for (final entry in series.entries)
      entry.key: entry.value.summary?.toJson(),
    'gpuTimeMs': null,
    'gpuTimeStatus':
        'unavailable: no GPU timer query is exposed by the current integration',
    'pipelineCacheGrowth': shaderPipelineGrowth,
  };

  void requireMeasurements() {
    for (final name in [
      'frameIntervalMs',
      'renderCpuMs',
      'simulationTickMs',
      'flutterUiMs',
      'flutterRasterMs',
    ]) {
      if (series[name]!.length == 0) {
        throw StateError('No $name measurements were captured');
      }
    }
  }
}
