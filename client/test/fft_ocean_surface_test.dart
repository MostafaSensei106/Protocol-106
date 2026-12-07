import 'package:flutter_test/flutter_test.dart';
import 'package:protocol106_client/features/training/game/fft_ocean_surface.dart';
import 'package:protocol106_client/features/training/game/terrain_layout.dart';

void main() {
  test('FFT water makes deterministic, time-varying multi-scale crests', () {
    final water = FftOceanSurface(TerrainLayout());
    final first = water.sampleHeights(0);
    final sameFrame = water.sampleHeights(0);
    final later = water.sampleHeights(1.25);
    final foam = water.sampleFoam(1.25);

    expect(
      first,
      hasLength(FftOceanSurface.crossCount * FftOceanSurface.flowCount),
    );
    expect(first, sameFrame);
    final mean = first.reduce((sum, value) => sum + value) / first.length;
    final variance =
        first.fold<double>(
          0,
          (sum, value) => sum + (value - mean) * (value - mean),
        ) /
        first.length;
    final maximum = first.reduce((a, b) => a > b ? a : b);
    final minimum = first.reduce((a, b) => a < b ? a : b);
    final changed = Iterable<int>.generate(first.length)
        .where((i) => (first[i] - later[i]).abs() > .001)
        .length;

    expect(variance, greaterThan(.01));
    expect(maximum, greaterThan(.25));
    expect(minimum, lessThan(-.25));
    expect(changed, greaterThan(first.length ~/ 2));
    expect(foam.reduce((a, b) => a > b ? a : b), greaterThan(.2));
    expect(
      foam.where((value) => value > .1).length,
      lessThan(foam.length ~/ 2),
    );
  });
}
