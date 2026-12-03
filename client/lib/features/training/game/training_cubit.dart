import 'dart:math' as math;

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vector_math/vector_math.dart';

import '../../../core/audio/game_audio.dart';
import '../../../core/config/app_config.dart';
import 'arena_layout.dart';
import 'player_controller.dart';
import 'training_state.dart';
import 'weapon_state.dart';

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
  TrainingCubit() : super(const TrainingState());
  final arena = ArenaLayout();
  final player = PlayerController();
  final input = GameInput();
  final weapon = WeaponState();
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
    final was = weapon.reloading;
    weapon.reload();
    if (!was && weapon.reloading) onSound?.call(SoundCue.reload);
    _publish();
  }

  void equip(WeaponType type) {
    if (state.phase != GamePhase.playing) return;
    weapon.switchTo(type);
    _publish();
  }

  void reset() {
    player.reset();
    weapon.reset();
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
    player.step(input, arena, dt);
    for (final target in targets) {
      target.tick(dt, elapsed);
    }
    if (player.grounded && player.horizontalSpeed > 1) {
      _stepTime += dt * player.horizontalSpeed;
      if (_stepTime > 2.2) {
        _stepTime = 0;
        onSound?.call(SoundCue.step);
      }
    }
    final wasReloading = weapon.reloading;
    if (weapon.step(dt, trigger: input.firing)) {
      onSound?.call(
        weapon.type == WeaponType.rifle ? SoundCue.rifle : SoundCue.pistol,
      );
      _shoot();
    } else if (!wasReloading && weapon.reloading) {
      onSound?.call(SoundCue.reload);
    }
  }

  void _shoot() {
    shots++;
    final origin = player.eye, direction = player.forward;
    var nearest = 100.0;
    TrainingTarget? victim;
    for (final box in arena.boxes) {
      final distance = box.rayDistance(origin, direction);
      if (distance != null) nearest = math.min(nearest, distance);
    }
    // Floor and ceiling are also solid for hitscan shots.
    if (direction.y.abs() > 1e-8) {
      final plane = (direction.y > 0 ? ArenaLayout.ceiling : 0);
      final t = (plane - origin.y) / direction.y;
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
    if (victim == null) return;
    hits++;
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
      reloadProgress: weapon.reloadProgress,
      hitMarker: hitMarker,
      elapsed: elapsed,
    ),
  );
}
