import 'package:flutter_test/flutter_test.dart';
import 'package:protocol106_client/core/rendering/sky_clock.dart';
import 'package:protocol106_client/core/settings/game_settings.dart';

void main() {
  test('sun rises east, sets west and points below the world at midnight', () {
    expect(solarDirection(6).x, closeTo(1, 1e-6));
    expect(solarDirection(18).x, closeTo(-1, 1e-6));
    expect(solarDirection(12).y, greaterThan(.8));
    expect(solarDirection(0).y, lessThan(-.8));
    for (var hour = 0; hour < 24; hour++) {
      expect(solarDirection(hour.toDouble()).length, closeTo(1, 1e-6));
    }
  });
  test('clouds move with simulation time independently of a frozen sun', () {
    final clock = SkyClock()..reset(17);
    clock.advance(30, cycle: false, dayMinutes: 20);
    expect(clock.hour, 17);
    expect(clock.cloudSeconds, 30);
    clock.advance(0, cycle: true, dayMinutes: 20);
    clock.advance(double.nan, cycle: true, dayMinutes: 20);
    expect(clock.cloudSeconds, 30);
    clock.advance(60, cycle: true, dayMinutes: 1);
    expect(clock.hour, closeTo(17, 1e-6));
    clock.advance(15, cycle: true, dayMinutes: 1);
    expect(clock.hour, closeTo(23, 1e-6));
  });
  test('night lamps fade through twilight and are off in daylight', () {
    final clock = SkyClock()..reset(12);
    expect(clock.nightLightGain, 0);
    clock.reset(0);
    expect(clock.nightLightGain, 1);
    clock.reset(18);
    expect(clock.nightLightGain, closeTo(.5, 1e-6));
    clock.reset(17.8);
    final sunsetGain = clock.nightLightGain;
    clock.reset(18.2);
    expect(clock.nightLightGain, greaterThan(sunsetGain));
  });
  test('night has no direct sunlight; twilight and noon remain distinct', () {
    final clock = SkyClock()..reset(0);
    expect(clock.sunlight, 0);
    expect(clock.daylight, 0);
    clock.reset(6);
    expect(clock.sunlight, closeTo(0, 1e-6));
    expect(clock.daylight, greaterThan(0));
    clock.reset(12);
    expect(clock.sunlight, 1);
    expect(clock.daylight, 1);
    expect(clock.warmth, 0);
  });
  test(
    'weather and cycle settings round trip without changing existing prefs',
    () {
      for (final preset in SkyPreset.values) {
        final settings = GameSettings(
          skyPreset: preset,
          timeOfDay: preset.hour,
          dayCycle: true,
          dayMinutes: 8,
          cloudSpeed: 2,
        );
        expect(GameSettings.fromJson(settings.toJson()), settings);
      }
      expect(GameSettings.fromJson({}).skyPreset, SkyPreset.clear);
      expect(GameSettings.fromJson({}).dayCycle, isFalse);
    },
  );
}
