import 'package:vector_math/vector_math.dart';

import 'level_manifest.dart';

typedef LevelTriggerEvent = ({LevelTrigger trigger, bool entering});

/// Sweep the player's feet against a volume expanded by the player's extents.
bool bodyCrossesLevelVolume(
  Vector3 from,
  Vector3 to,
  Vector3 center,
  Vector3 size, {
  required double radius,
  required double height,
}) {
  final low = center - size * .5 - Vector3(radius, height, radius);
  final high = center + size * .5 + Vector3(radius, 0, radius);
  var near = 0.0, far = 1.0;
  for (var axis = 0; axis < 3; axis++) {
    final min = low[axis] + 1e-6, max = high[axis] - 1e-6;
    final delta = to[axis] - from[axis];
    if (delta.abs() < 1e-10) {
      if (from[axis] < min || from[axis] > max) return false;
      continue;
    }
    var a = (min - from[axis]) / delta, b = (max - from[axis]) / delta;
    if (a > b) {
      final swap = a;
      a = b;
      b = swap;
    }
    if (a > near) near = a;
    if (b < far) far = b;
    if (near > far) return false;
  }
  return true;
}

class LevelRegionTracker {
  LevelRegionTracker(this.metadata);
  final LevelMetadata metadata;
  final _inside = <String>{}, _consumed = <String>{};
  Vector3? _previous;
  LevelAudioZone? activeAudioZone;

  List<LevelTriggerEvent> advance(
    Vector3 feet, {
    required Vector3 listener,
    required double radius,
    required double height,
  }) {
    final events = <LevelTriggerEvent>[];
    for (final trigger in metadata.triggers) {
      final wasInside = _inside.contains(trigger.id);
      if (trigger.once && _consumed.contains(trigger.id) && !wasInside) {
        continue;
      }
      final inside = bodyCrossesLevelVolume(
        feet,
        feet,
        trigger.center,
        trigger.size,
        radius: radius,
        height: height,
      );
      final crossed =
          _previous != null &&
          bodyCrossesLevelVolume(
            _previous!,
            feet,
            trigger.center,
            trigger.size,
            radius: radius,
            height: height,
          );
      final entered = !wasInside && (inside || crossed);
      if (entered) {
        events.add((trigger: trigger, entering: true));
        if (trigger.once) _consumed.add(trigger.id);
      }
      if ((wasInside || entered) && !inside) {
        events.add((trigger: trigger, entering: false));
      }
      if (inside) {
        _inside.add(trigger.id);
      } else {
        _inside.remove(trigger.id);
      }
    }
    _previous = feet.clone();
    LevelAudioZone? selected;
    for (final zone in metadata.audioZones) {
      final low = zone.center - zone.size * .5,
          high = zone.center + zone.size * .5;
      if (listener.x < low.x ||
          listener.x > high.x ||
          listener.y < low.y ||
          listener.y > high.y ||
          listener.z < low.z ||
          listener.z > high.z) {
        continue;
      }
      if (selected == null ||
          zone.priority > selected.priority ||
          (zone.priority == selected.priority &&
              zone.id.compareTo(selected.id) < 0)) {
        selected = zone;
      }
    }
    activeAudioZone = selected;
    return events;
  }

  void reset() {
    _inside.clear();
    _consumed.clear();
    _previous = null;
    activeAudioZone = null;
  }
}
