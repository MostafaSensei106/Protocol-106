import 'dart:math' as math;

import 'package:vector_math/vector_math.dart';

import '../../../core/physics/kinematic_body.dart';

enum TraversalKind { mantle, vault }

final class TraversalConfig {
  const TraversalConfig({
    this.reach = .8,
    this.minHeight = .35,
    this.maxHeight = 1.45,
    this.vaultHeight = .9,
    this.vaultDepth = 1.4,
    this.maxDistance = 3,
    this.mantleSeconds = .55,
    this.vaultSeconds = .45,
    this.clearance = .12,
  }) : assert(reach > 0 && minHeight > 0 && maxHeight >= minHeight),
       assert(
         vaultHeight >= minHeight && vaultHeight <= maxHeight && vaultDepth > 0,
       ),
       assert(
         maxDistance > 0 &&
             mantleSeconds > 0 &&
             vaultSeconds > 0 &&
             clearance > 0,
       );
  final double reach,
      minHeight,
      maxHeight,
      vaultHeight,
      vaultDepth,
      maxDistance;
  final double mantleSeconds, vaultSeconds, clearance;
}

final class TraversalPlan {
  TraversalPlan({
    required this.kind,
    required Vector3 start,
    required Vector3 destination,
    required this.crest,
    required this.duration,
  }) : start = start.clone(),
       destination = destination.clone();
  final TraversalKind kind;
  final Vector3 start, destination;
  final double crest, duration;

  Vector3 at(double progress) {
    final t = progress.clamp(0.0, 1.0);
    final lift = Vector3(start.x, crest, start.z);
    final across = Vector3(destination.x, crest, destination.z);
    Vector3 interpolate(Vector3 a, Vector3 b, double f) =>
        a + (b - a) * (f * f * (3 - 2 * f));
    if (t < .35) return interpolate(start, lift, t / .35);
    if (t < .8) return interpolate(lift, across, (t - .35) / .45);
    return interpolate(across, destination, (t - .8) / .2);
  }
}

/// Plans only grounded, static AABB traversal. All segments are checked at
/// body-sized intervals again at runtime, so a new blocker cancels the move.
final class ObstacleTraversal {
  ObstacleTraversal({this.config = const TraversalConfig()});
  final TraversalConfig config;
  TraversalPlan? plan;
  double _elapsed = 0;
  bool get active => plan != null;

  bool tryStart({
    required KinematicBody body,
    required Vector3 forward,
    required Iterable<CollisionBox> boxes,
    required double height,
    required Vector3 min,
    required Vector3 max,
    required double Function(double, double) floorAt,
  }) {
    if (active || !body.grounded) return false;
    final direction = Vector3(forward.x, 0, forward.z);
    if (direction.length2 < .01) return false;
    direction.normalize();
    final candidates = <({CollisionBox box, double near, double far})>[];
    for (final box in boxes) {
      final rise = box.max.y - body.position.y;
      if (rise < config.minHeight || rise > config.maxHeight) continue;
      final hit = _horizontalRay(body.position, direction, box);
      if (hit != null && hit.near >= 0 && hit.near <= config.reach) {
        candidates.add((box: box, near: hit.near, far: hit.far));
      }
    }
    candidates.sort((a, b) => a.near.compareTo(b.near));
    for (final hit in candidates) {
      final box = hit.box, low = box.min, high = box.max;
      final rise = high.y - body.position.y;
      TraversalPlan? candidate;
      if (rise <= config.vaultHeight &&
          hit.far - hit.near <= config.vaultDepth) {
        final destination =
            body.position + direction * (hit.far + body.radius + .08);
        destination.y = floorAt(destination.x, destination.z);
        if ((destination.y - body.position.y).abs() <= .6 &&
            (destination - body.position).length <= config.maxDistance) {
          candidate = TraversalPlan(
            kind: TraversalKind.vault,
            start: body.position,
            destination: destination,
            crest: high.y + config.clearance,
            duration: config.vaultSeconds,
          );
        }
      }
      if (candidate != null &&
          _clear(candidate, body, height, boxes, min, max, floorAt)) {
        plan = candidate;
        _elapsed = 0;
        return true;
      }
      // A narrow rail can be vaulted, but cannot support a standing capsule.
      final margin = body.radius + .04;
      if (high.x - low.x < margin * 2 || high.z - low.z < margin * 2) continue;
      final destination = body.position + direction * (hit.near + margin);
      destination.x = destination.x.clamp(low.x + margin, high.x - margin);
      destination.z = destination.z.clamp(low.z + margin, high.z - margin);
      destination.y = high.y;
      if ((destination - body.position).length > config.maxDistance) continue;
      candidate = TraversalPlan(
        kind: TraversalKind.mantle,
        start: body.position,
        destination: destination,
        crest: high.y + config.clearance,
        duration: config.mantleSeconds,
      );
      if (_clear(candidate, body, height, boxes, min, max, floorAt)) {
        plan = candidate;
        _elapsed = 0;
        return true;
      }
    }
    return false;
  }

  void step(
    KinematicBody body,
    double height,
    Iterable<CollisionBox> boxes,
    Vector3 min,
    Vector3 max,
    double Function(double, double) floorAt,
    double dt,
  ) {
    final current = plan;
    if (current == null || dt <= 0 || !dt.isFinite) return;
    _elapsed = math.min(current.duration, _elapsed + dt);
    final target = current.at(_elapsed / current.duration);
    if (!_segmentClear(
      body.position,
      target,
      body,
      height,
      boxes,
      min,
      max,
      floorAt,
    )) {
      cancel();
      body.velocity.setZero();
      body.grounded = false;
      return;
    }
    body.position.setFrom(target);
    body.velocity.setZero();
    body.grounded = false;
    if (_elapsed >= current.duration) {
      body.grounded = true;
      cancel();
    }
  }

  void cancel() {
    plan = null;
    _elapsed = 0;
  }

  bool _clear(
    TraversalPlan path,
    KinematicBody body,
    double height,
    Iterable<CollisionBox> boxes,
    Vector3 min,
    Vector3 max,
    double Function(double, double) floorAt,
  ) {
    var previous = path.start;
    for (var i = 1; i <= 32; i++) {
      final next = path.at(i / 32);
      if (!_segmentClear(
        previous,
        next,
        body,
        height,
        boxes,
        min,
        max,
        floorAt,
      )) {
        return false;
      }
      previous = next;
    }
    return true;
  }

  bool _segmentClear(
    Vector3 from,
    Vector3 to,
    KinematicBody body,
    double height,
    Iterable<CollisionBox> boxes,
    Vector3 min,
    Vector3 max,
    double Function(double, double) floorAt,
  ) {
    final steps = math.max(
      1,
      ((to - from).length / (body.radius * .25)).ceil(),
    );
    for (var i = 1; i <= steps; i++) {
      final point = from + (to - from) * (i / steps);
      if (point.x - body.radius < min.x ||
          point.x + body.radius > max.x ||
          point.z - body.radius < min.z ||
          point.z + body.radius > max.z ||
          point.y + height > max.y ||
          point.y < min.y ||
          point.y < floorAt(point.x, point.z) - .001 ||
          !body.canOccupy(boxes, height, at: point)) {
        return false;
      }
    }
    return true;
  }

  ({double near, double far})? _horizontalRay(
    Vector3 origin,
    Vector3 direction,
    CollisionBox box,
  ) {
    var near = 0.0, far = double.infinity;
    final low = box.min, high = box.max;
    for (final axis in [0, 2]) {
      if (direction[axis].abs() < 1e-8) {
        if (origin[axis] < low[axis] || origin[axis] > high[axis]) return null;
      } else {
        var a = (low[axis] - origin[axis]) / direction[axis];
        var b = (high[axis] - origin[axis]) / direction[axis];
        if (a > b) {
          final swap = a;
          a = b;
          b = swap;
        }
        near = math.max(near, a);
        far = math.min(far, b);
        if (far < near) return null;
      }
    }
    return (near: near, far: far);
  }
}
