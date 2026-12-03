import 'dart:math' as math;

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vector_math/vector_math.dart';

import '../../../core/audio/game_audio.dart';
import '../../../core/config/app_config.dart';
import 'arena_layout.dart';
import 'player_controller.dart';
import 'training_state.dart';
import 'weapon_state.dart';
import 'weapon_animation.dart';
import 'weapon_pickup.dart';

class TrainingTarget {
  TrainingTarget(this.origin, {this.moving = false})
    : position = origin.clone();
  final Vector3 origin;
  final bool moving;
  final Vector3 position;
  int hp = 100;
  double respawn = 0, flash = 0;
  bool get active => respawn == 0;
  void tick(double dt, double elapsed) {
    flash = math.max(0, flash - dt);
    if (respawn > 0) {
      respawn = math.max(0, respawn - dt);
      if (respawn == 0) hp = 100;
    }
    if (moving) position.x = origin.x + math.sin(elapsed * 0.8) * 1.5;
  }
}

class TrainingCubit extends Cubit<TrainingState> {
  TrainingCubit() : super(const TrainingState()) {
    _resetPickups();
  }
  final arena = ArenaLayout();
  final player = PlayerController();
  final _previousEye = Vector3(0, PlayerController.eyeHeight, -8);
  Vector3 get renderEye {
    final eye = player.eye;
    if ((eye - _previousEye).length2 > 1) return eye;
    final alpha = (_accumulator / AppConfig.simulationStep).clamp(0.0, 1.0);
    return _previousEye * (1 - alpha) + eye * alpha;
  }

  final input = GameInput();
  final weapon = WeaponState();
  final inventory = <WeaponType>[WeaponType.rifle, WeaponType.pistol];
  final pickups = <WeaponPickup>[];
  int _nextPickupId = 0;
  double landingImpulse = 0;
  bool _wasAiming = false, _lastTrigger = false;
  int _foot = 0;
  int? preferredPickupId;

  WeaponPickup? get nearbyPickup {
    for (final pickup in pickups) {
      if (pickup.id == preferredPickupId &&
          (pickup.position - player.position).length < 1.8) {
        return pickup;
      }
    }
    WeaponPickup? nearest;
    var distance = 1.8;
    for (final pickup in pickups) {
      final delta = pickup.position - player.position;
      final d = delta.length;
      if (d < distance) {
        nearest = pickup;
        distance = d;
      }
    }
    return nearest;
  }

  void _resetPickups() {
    pickups.clear();
    _nextPickupId = 0;
    final positions = [
      Vector3(-9, 0.95, -6),
      Vector3(-9, 0.95, -2),
      Vector3(-9, 0.95, 2),
      Vector3(9, 0.95, -6),
      Vector3(9, 0.95, -2),
      Vector3(9, 0.95, 2),
    ];
    for (var i = 0; i < 6; i++) {
      final type = WeaponType.values[i];
      pickups.add(
        WeaponPickup(
          id: _nextPickupId++,
          type: type,
          position: positions[i],
          ammo: type.magazine,
          onRack: true,
        ),
      );
    }
  }

  void equipSlot(int slot) {
    if (slot >= 0 && slot < inventory.length) equip(inventory[slot]);
  }

  void pickUp() {
    if (state.phase != GamePhase.playing) return;
    final pickup = nearbyPickup;
    if (pickup == null) return;
    pickups.remove(pickup);
    if (inventory.contains(pickup.type)) {
      if (weapon.type != pickup.type) weapon.switchTo(pickup.type);
      _dropCurrent();
    } else if (inventory.length >= 2) {
      _dropCurrent();
    }
    inventory.add(pickup.type);
    weapon.switchTo(pickup.type, rounds: pickup.ammo);
    _publish();
  }

  void drop() {
    if (state.phase != GamePhase.playing || weapon.type == WeaponType.unarmed) {
      return;
    }
    _dropCurrent();
    weapon.switchTo(inventory.isEmpty ? WeaponType.unarmed : inventory.first);
    _publish();
  }

  void _dropCurrent() {
    final type = weapon.type;
    if (type == WeaponType.unarmed) return;
    final direction = Vector3(math.sin(player.yaw), 0, math.cos(player.yaw));
    final point = player.position + direction * 1.0;
    point.x = point.x.clamp(
      -ArenaLayout.halfSize + 1,
      ArenaLayout.halfSize - 1,
    );
    point.z = point.z.clamp(
      -ArenaLayout.halfSize + 1,
      ArenaLayout.halfSize - 1,
    );
    point.y = 0.18;
    // Drop above any cover under the muzzle, rather than inside its collider.
    for (final box in arena.boxes) {
      final a = box.min, b = box.max;
      if (point.x >= a.x &&
          point.x <= b.x &&
          point.z >= a.z &&
          point.z <= b.z) {
        point.y = math.max(point.y, b.y + 0.18);
      }
    }
    for (var attempt = 0; attempt < 8; attempt++) {
      final crowded = pickups.any(
        (pickup) =>
            (pickup.position.x - point.x).abs() < 0.45 &&
            (pickup.position.z - point.z).abs() < 0.45,
      );
      if (!crowded) break;
      point.x = (point.x + player.right.x * 0.55).clamp(
        -ArenaLayout.halfSize + 1,
        ArenaLayout.halfSize - 1,
      );
      point.z = (point.z + player.right.z * 0.55).clamp(
        -ArenaLayout.halfSize + 1,
        ArenaLayout.halfSize - 1,
      );
    }
    pickups.add(
      WeaponPickup(
        id: _nextPickupId++,
        type: type,
        position: point,
        ammo: weapon.ammo,
      ),
    );
    inventory.remove(type);
  }

  final targets = <TrainingTarget>[
    TrainingTarget(Vector3(0, 1.58, 8)),
    TrainingTarget(Vector3(-7, 2.0, 7)),
    TrainingTarget(Vector3(-3.5, 1.65, 9)),
    TrainingTarget(Vector3(4, 2.2, 8), moving: true),
    TrainingTarget(Vector3(8, 1.6, 5)),
  ];
  void Function(SoundCue)? onSound;
  double elapsed = 0,
      hitMarker = 0,
      _accumulator = 0,
      _hudTime = 0,
      _stepTime = 0;
  int score = 0, hits = 0, shots = 0, destroyed = 0;
  Vector3? impact;
  double impactTime = 0;

  void loading() => emit(state.copyWith(phase: GamePhase.loading, error: null));
  void fail(Object error) =>
      emit(state.copyWith(phase: GamePhase.failed, error: error.toString()));
  void start() {
    input.clear();
    _accumulator = 0;
    emit(state.copyWith(phase: GamePhase.playing, error: null));
  }

  void pause() {
    if (state.phase != GamePhase.playing) return;
    input.clear();
    emit(state.copyWith(phase: GamePhase.paused));
  }

  void notice(String message) {
    if (!isClosed) emit(state.copyWith(notice: message));
  }

  void reload() {
    if (state.phase != GamePhase.playing) return;
    weapon.reload();
    _publish();
  }

  void equip(WeaponType type) {
    if (state.phase != GamePhase.playing) return;
    if (!inventory.contains(type)) return;
    weapon.switchTo(type);
    onSound?.call(SoundCue.equip);
    _publish();
  }

  void reset() {
    player.reset();
    _previousEye.setFrom(player.eye);
    weapon.reset();
    inventory
      ..clear()
      ..addAll([WeaponType.rifle, WeaponType.pistol]);
    _resetPickups();
    landingImpulse = 0;
    _wasAiming = false;
    _lastTrigger = false;
    _foot = 0;
    input.clear();
    elapsed = 0;
    score = 0;
    hits = 0;
    shots = 0;
    destroyed = 0;
    hitMarker = 0;
    impact = null;
    impactTime = 0;
    _accumulator = 0;
    for (final target in targets) {
      target.hp = 100;
      target.respawn = 0;
      target.flash = 0;
      target.position.setFrom(target.origin);
    }
    _publish();
  }

  void advance(double dt) {
    if (state.phase != GamePhase.playing) return;
    _accumulator += dt.clamp(0, 0.1);
    while (_accumulator >= AppConfig.simulationStep) {
      _step(AppConfig.simulationStep);
      _accumulator -= AppConfig.simulationStep;
    }
    _hudTime += dt;
    if (_hudTime >= 1 / 15) {
      _hudTime = 0;
      _publish();
    }
  }

  void _step(double dt) {
    elapsed += dt;
    hitMarker = math.max(0, hitMarker - dt);
    impactTime = math.max(0, impactTime - dt);
    final wasGrounded = player.grounded;
    final verticalSpeed = player.velocity.y;
    _previousEye.setFrom(player.eye);
    player.step(input, arena, dt);
    landingImpulse *= math.exp(-10 * dt);
    if (!wasGrounded && player.grounded) {
      landingImpulse = math.min(1, -verticalSpeed / 9);
    }
    for (final target in targets) {
      target.tick(dt, elapsed);
    }
    if (player.grounded && player.horizontalSpeed > 1) {
      _stepTime += dt * player.horizontalSpeed;
      if (_stepTime > 2.2) {
        _stepTime = 0;
        onSound?.call((_foot++).isEven ? SoundCue.step : SoundCue.step2);
      }
    }
    if (input.aiming && !_wasAiming) onSound?.call(SoundCue.zoom);
    _wasAiming = input.aiming;
    if (input.firing &&
        !_lastTrigger &&
        weapon.ammo == 0 &&
        !weapon.reloading) {
      onSound?.call(SoundCue.empty);
    }
    _lastTrigger = input.firing;
    final wasReloading = weapon.reloading;
    final previousReload = weapon.reloadProgress;
    if (weapon.step(dt, trigger: input.firing)) {
      onSound?.call(switch (weapon.type) {
        WeaponType.pistol => SoundCue.pistol,
        WeaponType.shotgun => SoundCue.shotgun,
        WeaponType.sniper => SoundCue.sniper,
        WeaponType.carbine => SoundCue.carbine,
        WeaponType.smg => SoundCue.smg,
        _ => SoundCue.rifle,
      });
      _shoot();
    }
    if (wasReloading) {
      final progress = weapon.reloading ? weapon.reloadProgress : 1.0;
      for (final beat in reloadBeats(weapon.type)) {
        if (previousReload < beat.time && progress >= beat.time) {
          onSound?.call(beat.cue);
        }
      }
    }
  }

  void _shoot() {
    shots++;
    var connected = false;
    for (var pellet = 0; pellet < weapon.type.pellets; pellet++) {
      final offset = weapon.type.spread;
      final x = (pellet % 3 - 1) * offset, y = (pellet ~/ 3 - 0.5) * offset;
      final direction = (player.forward + player.right * x + Vector3(0, y, 0))
          .normalized();
      connected = _traceShot(direction) || connected;
    }
    if (connected) hits++;
  }

  bool _traceShot(Vector3 direction) {
    final origin = player.eye;
    var nearest = 100.0;
    TrainingTarget? victim;
    for (final box in arena.boxes) {
      final distance = box.rayDistance(origin, direction);
      if (distance != null) nearest = math.min(nearest, distance);
    }
    // Only the floor bounds vertical shots in the open-air range.
    if (direction.y < -1e-8) {
      final t = -origin.y / direction.y;
      if (t > 0) nearest = math.min(nearest, t);
    }
    for (final target in targets) {
      if (!target.active) continue;
      final offset = origin - target.position;
      final b = offset.dot(direction), c = offset.length2 - 0.42 * 0.42;
      final d = b * b - c;
      if (d < 0) continue;
      final t = -b - math.sqrt(d);
      if (t >= 0 && t < nearest) {
        nearest = t;
        victim = target;
      }
    }
    impact = origin + direction * nearest;
    impactTime = 0.12;
    if (victim == null) return false;
    score += 10;
    hitMarker = 0.16;
    victim.flash = 0.12;
    victim.hp -= weapon.type.damage;
    if (victim.hp <= 0) {
      victim.respawn = 2;
      destroyed++;
      score += 100;
      onSound?.call(SoundCue.kill);
    } else {
      onSound?.call(SoundCue.hit);
    }
    return true;
  }

  void _publish() => emit(
    state.copyWith(
      score: score,
      hits: hits,
      shots: shots,
      destroyed: destroyed,
      ammo: weapon.ammo,
      weapon: weapon.type,
      reloading: weapon.reloading,
      aiming: input.aiming,
      sliding: player.sliding,
      reloadProgress: weapon.reloadProgress,
      hitMarker: hitMarker,
      elapsed: elapsed,
      pickupPrompt: nearbyPickup == null
          ? ''
          : 'F  TAKE ${nearbyPickup!.type.label}  /  ${nearbyPickup!.ammo} ROUNDS',
      slots: inventory.map((type) => type.label).toList(),
    ),
  );
}
