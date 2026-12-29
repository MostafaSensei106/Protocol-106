import 'dart:math' as math;

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vector_math/vector_math.dart';

import '../../../core/audio/game_audio.dart';
import '../../../core/config/app_config.dart';
import '../../../core/levels/level_collision.dart';
import '../../../core/levels/level_manifest.dart';
import '../../../core/levels/level_regions.dart';
import '../../../core/physics/fixed_step_loop.dart';
import '../../../core/physics/dropped_weapon_body.dart';
import 'facility_layout.dart';
import '../../../game/combat/combat_announcer.dart';
import '../../../game/economy/purchase_service.dart';
import '../../../game/player/player_account.dart';
import '../../../game/session/game_session.dart';
import '../../../game/weapons/weapon_definition.dart';
import 'arena_layout.dart';
import 'breakable_glass.dart';
import 'player_controller.dart';
import 'shot_impact.dart';
import 'training_drill.dart';
import 'campus_traversal_run.dart';
import 'training_grenade.dart';
import 'training_state.dart';
import 'weapon_animation.dart';
import 'weapon_feedback.dart';
import 'weapon_pickup.dart';
import 'weapon_state.dart';

class TrainingTarget {
  TrainingTarget(
    this.origin, {
    this.moving = false,
    this.circular = false,
    this.popup = false,
    this.yaw = 0,
  }) : position = origin.clone();
  final Vector3 origin;
  final bool moving, circular, popup;
  final double yaw;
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
    if (popup) {
      position.y =
          origin.y - math.max(0, math.sin(elapsed * .6 + origin.x)) * 2.7;
    }
  }
}

class TrainingCubit extends Cubit<TrainingState> {
  TrainingCubit() : super(const TrainingState()) {
    _resetPickups();
    targets.addAll(
      CampusPlan.targets.map(
        (target) => TrainingTarget(
          target.position,
          moving: target.moving,
          circular: target.circular,
          popup: target.popup,
          yaw: target.yaw,
        ),
      ),
    );
    announcer.onAnnounce = (event) {
      const highCycle = [
        SoundCue.annihilation,
        SoundCue.eradication,
        SoundCue.unstoppable,
        SoundCue.dominating,
        SoundCue.multiKill,
      ];
      onSound?.call(switch (event) {
        Announcement.firstBlood => SoundCue.firstBlood,
        Announcement.doubleKill => SoundCue.doubleKill,
        Announcement.tripleKill => SoundCue.tripleKill,
        Announcement.multiKill => SoundCue.killshot,
        Announcement.rampage => SoundCue.multiKill,
        Announcement.dominating => SoundCue.dominating,
        Announcement.unstoppable => SoundCue.unstoppable,
        Announcement.annihilation => SoundCue.annihilation,
        Announcement.eradication => SoundCue.eradication,
        Announcement.godlike =>
          highCycle[announcer.currentStreak % highCycle.length],
        Announcement.terroristsWin => SoundCue.terroristsWin,
        Announcement.counterTerroristsWin => SoundCue.counterTerroristsWin,
      });
    };
  }
  ArenaLayout arena = ArenaLayout();
  final glass = BreakableGlass();
  LevelManifest? level;
  LevelRegionTracker? regions;
  void Function(LevelTriggerEvent)? onLevelTrigger;

  void configureLevel(LevelManifest definition) {
    if (state.phase != GamePhase.ready && state.phase != GamePhase.loading) {
      throw StateError(
        'A level can only be configured before starting the scene',
      );
    }
    final candidate = ArenaLayout.fromLevel(definition);
    validateLevelClearance(
      definition,
      radius: PlayerController.radius,
      height: PlayerController.height,
    );
    glass.reset(arena);
    arena = candidate;
    level = definition;
    regions = LevelRegionTracker(definition.metadata);
    targets
      ..clear()
      ..addAll(
        definition.targets.map(
          (target) =>
              TrainingTarget(target.position.clone(), moving: target.moving),
        ),
      );
    reset();
  }

  final session = GameSession();
  final announcer = CombatAnnouncer();
  bool _roundAnnounced = false;
  bool buyOpen = false;
  String buyMessage = '';
  double hurtTime = 0, _returnFire = 2.5;
  bool _rangeAlert = false;
  bool get controlsAllowed =>
      !buyOpen && session.canMove && session.player.vitals.alive;
  PurchaseContext get purchaseContext => (
    round: session.round,
    inZone: inBuyZone,
    buyTime:
        session.tactical && session.buyTime && state.phase == GamePhase.playing,
  );
  bool get inBuyZone {
    final team = session.player.team == CombatTeam.attackers ? 'a' : 'b';
    final zones = level?.buyZones;
    if (zones == null) {
      return (player.position.x).abs() <= 5 &&
          (player.position.z + 13).abs() <= 10;
    }
    return zones.any((zone) {
      final delta = player.position - zone.center;
      return (zone.team == team || zone.team == 'neutral') &&
          delta.x.abs() <= zone.size.x / 2 &&
          delta.z.abs() <= zone.size.z / 2 &&
          delta.y.abs() <= zone.size.y / 2;
    });
  }

  void setBuyOpen(bool open) {
    if (open && (!session.tactical || state.phase != GamePhase.playing)) return;
    buyOpen = open;
    buyMessage = '';
    input.clear();
    player.velocity.x = player.velocity.z = 0;
    player.slideRemaining = 0;
    player.traversal.cancel();
    _publish();
  }

  PurchaseResult buy(String commandId, String itemId) {
    final result = session.purchases.buy(commandId, itemId, purchaseContext);
    if (result.applied) {
      if (result.dropped case final dropped?) {
        _spawnDrop(dropped.definition.type, dropped.ammo, instance: dropped);
      }
      if (result.receipt?.weapon case final owned?) weapon.bind(owned);
      _syncInventory();
    }
    buyMessage = result.status.message;
    _publish();
    return result;
  }

  PurchaseResult refund(String commandId, String receiptId) {
    final result = session.purchases.refund(
      commandId,
      receiptId,
      purchaseContext,
    );
    if (result.applied) {
      _syncInventory();
      if (!session.player.weapons.contains(weapon.instance)) {
        weapon.bind(session.player.weapons.firstOrNull);
      }
    }
    buyMessage = result.status.message;
    _publish();
    return result;
  }

  void _syncInventory() {
    if (!session.tactical) return;
    inventory
      ..clear()
      ..addAll(session.player.weapons.map((item) => item.definition.type));
    flashCount = session.player.count('flash');
    smokeCount = session.player.count('smoke');
  }

  void startTacticalRange() => reset(tactical: true);
  void takeDamage(double amount, {HitRegion region = HitRegion.torso}) {
    if (!session.tactical ||
        state.phase != GamePhase.playing ||
        session.phase != RoundPhase.live) {
      return;
    }
    final damage = session.player.vitals.damage(amount, region: region);
    if (damage.healthLost > 0 || damage.armorLost > 0) hurtTime = .4;
    if (damage.died) {
      for (final item in session.player.weapons.toList()) {
        session.player.removeWeapon(item.id);
        item.dropped = true;
        _spawnDrop(item.definition.type, item.ammo, instance: item);
      }
      session.player.clearConsumables();
      weapon.bind(null);
      _syncInventory();
      input.clear();
      session.finishRound(false);
    }
    _publish();
  }

  final player = PlayerController();
  final _previousEye = Vector3(0, PlayerController.eyeHeight, -8);
  final simulationLoop = FixedStepLoop(fixedDelta: AppConfig.simulationStep);
  double get renderAlpha => simulationLoop.alpha;
  Vector3 get renderEye {
    final eye = player.eye;
    if ((eye - _previousEye).length2 > 1) return eye;
    final alpha = renderAlpha;
    return _previousEye * (1 - alpha) + eye * alpha;
  }

  final input = GameInput();
  final drill = TrainingDrill();
  final campusCourse = CampusTraversalRun();
  final weapon = WeaponState();
  final feedback = WeaponFeedback();
  Vector3 get aimForward => feedback.direction(player.yaw, player.pitch);
  Vector3 renderAimForward({bool smooth = false}) => feedback.direction(
    smooth ? player.mouse.visualYaw : player.yaw,
    smooth ? player.mouse.visualPitch : player.pitch,
    alpha: renderAlpha,
  );
  final grenades = <TrainingGrenade>[];
  int flashCount = 2, smokeCount = 2, _grenadeId = 0;
  double _throwCooldown = 0,
      _restock = 0,
      flashRemaining = 0,
      flashStrength = 0;
  int lastDamage = 0, scoreAward = 0;
  bool headshot = false;
  double combatTextTime = 0;

  void throwGrenade(GrenadeType type) {
    if (state.phase != GamePhase.playing ||
        !controlsAllowed ||
        _throwCooldown > 0) {
      return;
    }
    if (type == GrenadeType.flash ? flashCount == 0 : smokeCount == 0) return;
    if (type == GrenadeType.flash) {
      flashCount--;
    } else {
      smokeCount--;
    }
    if (session.tactical) {
      session.player.consumeUtility(
        type == GrenadeType.flash ? 'flash' : 'smoke',
      );
      _syncInventory();
    }
    _throwCooldown = .75;
    _restock = session.tactical ? 0 : 12;
    // Starts at the eye so close cover cannot be skipped by a forward offset.
    grenades.add(
      TrainingGrenade(
        _grenadeId++,
        type,
        player.eye.clone(),
        aimForward * 11 + Vector3(0, 3, 0) + player.velocity * .4,
      ),
    );
    onSound?.call(SoundCue.grenadeThrow);
    onSound?.call(SoundCue.fireInTheHole);
    _publish();
  }

  final inventory = <WeaponType>[WeaponType.rifle, WeaponType.pistol];
  final pickups = <WeaponPickup>[];
  int _nextPickupId = 0;
  final landingSpring = DampedSpring();
  double get landingImpulse => landingSpring.at(renderAlpha);
  bool _wasAiming = false, _lastTrigger = false;
  int _foot = 0;
  int? preferredPickupId;

  WeaponPickup? get nearbyPickup {
    for (final pickup in pickups) {
      if (pickup.id == preferredPickupId && _pickupDistance(pickup) < 1.8) {
        return pickup;
      }
    }
    WeaponPickup? nearest;
    var distance = 1.8;
    for (final pickup in pickups) {
      final d = _pickupDistance(pickup);
      if (d < distance) {
        nearest = pickup;
        distance = d;
      }
    }
    return nearest;
  }

  double _pickupDistance(WeaponPickup pickup) =>
      (pickup.position - (pickup.onRack ? player.eye : player.position)).length;

  void _resetPickups() {
    pickups.clear();
    _nextPickupId = 0;
    if (session.tactical) return;
    if (level case final definition?) {
      for (final pickup in definition.pickups) {
        final type = WeaponType.values.byName(pickup.weapon);
        pickups.add(
          WeaponPickup(
            id: _nextPickupId++,
            type: type,
            position: pickup.position.clone(),
            ammo: type.magazine,
            onRack: true,
          ),
        );
      }
      return;
    }
    final positions = FacilityLayout.weaponMounts;
    for (var i = 0; i < 6; i++) {
      final type = WeaponType.values[i];
      pickups.add(
        WeaponPickup(
          id: _nextPickupId++,
          type: type,
          position: positions[i],
          rotation: Quaternion.axisAngle(Vector3(1, 0, 0), math.pi / 2),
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
    if (state.phase != GamePhase.playing || !controlsAllowed) return;
    final pickup = nearbyPickup;
    if (pickup == null) return;
    if (session.tactical) {
      final owned = pickup.instance;
      if (owned == null) return;
      pickups.remove(pickup);
      final previous = session.player.inSlot(owned.definition.slot);
      if (previous != null) {
        previous.dropped = true;
        _spawnDrop(previous.definition.type, previous.ammo, instance: previous);
      }
      session.player.equip(owned);
      weapon.bind(owned);
      _syncInventory();
      _publish();
      return;
    }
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
    if (state.phase != GamePhase.playing ||
        !controlsAllowed ||
        weapon.type == WeaponType.unarmed) {
      return;
    }
    _dropCurrent();
    if (session.tactical) {
      weapon.bind(session.player.weapons.firstOrNull);
    } else {
      weapon.switchTo(inventory.isEmpty ? WeaponType.unarmed : inventory.first);
    }
    _publish();
  }

  void _dropCurrent() {
    final type = weapon.type;
    if (type == WeaponType.unarmed) return;
    final owned = weapon.instance;
    final rounds = weapon.ammo;
    if (session.tactical && owned != null) {
      session.player.removeWeapon(owned.id);
      owned.dropped = true;
    }
    _spawnDrop(type, rounds, instance: owned);
    if (session.tactical) {
      _syncInventory();
    } else {
      inventory.remove(type);
    }
  }

  void _spawnDrop(WeaponType type, int rounds, {WeaponInstance? instance}) {
    final forward = player.forward.normalized();
    final point = player.eye - Vector3(0, .22, 0);
    final body = DroppedWeaponBody(
      point,
      player.velocity * .7 + forward * 4.8 + Vector3(0, 1.25, 0),
      Quaternion.axisAngle(Vector3(0, 1, 0), player.yaw),
      player.right * 4.5 + forward * 2.8,
      halfExtents: type == WeaponType.pistol
          ? Vector3(.045, .09, .14)
          : Vector3(.055, .12, .39),
    );
    // Keep the entire prop clear of cover; never teleport it onto a roof.
    final origin = point.clone();
    for (final distance in [.55, .35, .15, 0.0]) {
      point.setFrom(origin + forward * distance);
      if (body.canOccupy(arena.boxes, arena.terrain.height)) break;
    }
    if (!body.canOccupy(arena.boxes, arena.terrain.height)) {
      point.setFrom(player.position + Vector3(0, player.bodyHeight * .5, 0));
      body.rotation.setFrom(
        Quaternion.axisAngle(Vector3(0, 1, 0), player.yaw) *
            Quaternion.axisAngle(Vector3(1, 0, 0), math.pi / 2),
      );
      body.velocity.setFrom(player.velocity * .3 + Vector3(0, .8, 0));
    }
    pickups.add(
      WeaponPickup(
        id: _nextPickupId++,
        type: type,
        position: point,
        ammo: rounds,
        instance: instance,
        body: body,
      ),
    );
    // Discard the oldest loose prop rather than growing an unbounded scene.
    final loose = pickups.where((pickup) => !pickup.onRack).toList();
    if (loose.length > 24) pickups.remove(loose.first);
  }

  final targets = <TrainingTarget>[
    TrainingTarget(Vector3(0, 1.22, 10)),
    TrainingTarget(Vector3(-6, 1.22, 16)),
    TrainingTarget(Vector3(6, 1.22, 16)),
    TrainingTarget(Vector3(-6, 4.22, 27), moving: true, popup: true),
    TrainingTarget(Vector3(6, 4.22, 36), moving: true, circular: true),
    TrainingTarget(Vector3(0, 4.2, 35), moving: true, circular: true),
  ];
  void Function(SoundCue)? onSound;
  void Function(SoundCue, Vector3)? onSpatialSound;
  double elapsed = 0, hitMarker = 0, _hudTime = 0, _stepTime = 0;
  int score = 0, hits = 0, shots = 0, destroyed = 0;
  Vector3? impact;
  final _shotImpacts = <ShotImpact>[];
  Iterable<ShotImpact> get shotImpacts => _shotImpacts;
  int _impactSequence = 0;
  int effectsRevision = 0;
  double impactTime = 0;

  void loading() => emit(state.copyWith(phase: GamePhase.loading, error: null));
  void fail(Object error) =>
      emit(state.copyWith(phase: GamePhase.failed, error: error.toString()));
  void start() {
    input.clear();
    simulationLoop.discardRemainder();
    emit(state.copyWith(phase: GamePhase.playing, error: null));
  }

  void pause() {
    if (state.phase != GamePhase.playing) return;
    input.clear();
    buyOpen = false;
    emit(state.copyWith(phase: GamePhase.paused, buyOpen: false));
  }

  void notice(String message) {
    if (!isClosed) emit(state.copyWith(notice: message));
  }

  void reload() {
    if (state.phase != GamePhase.playing || !controlsAllowed) return;
    weapon.reload();
    _publish();
  }

  void equip(WeaponType type) {
    if (state.phase != GamePhase.playing || buyOpen) return;
    if (!inventory.contains(type)) return;
    if (session.tactical) {
      weapon.bind(
        session.player.weapons
            .where((item) => item.definition.type == type)
            .firstOrNull,
      );
    } else {
      weapon.switchTo(type);
    }
    onSound?.call(SoundCue.equip);
    _publish();
  }

  void reset({bool? tactical}) {
    glass.reset(arena);
    announcer.reset();
    _roundAnnounced = false;
    session.reset(tactical: tactical ?? session.tactical);
    buyOpen = false;
    buyMessage = '';
    hurtTime = 0;
    _rangeAlert = false;
    _returnFire = 2.5;
    drill.reset();
    campusCourse.reset();
    regions?.reset();
    if (state.notice.isNotEmpty) notice('');
    final spawn = level?.spawns.first;
    player.reset(spawn: spawn?.position, spawnYaw: spawn?.yaw ?? 0);
    _previousEye.setFrom(player.eye);
    weapon.reset();
    inventory
      ..clear()
      ..addAll([WeaponType.rifle, WeaponType.pistol]);
    _syncInventory();
    if (session.tactical) weapon.bind(session.player.weapons.firstOrNull);
    _resetPickups();
    landingSpring.reset();
    feedback.reset();
    grenades.clear();
    flashCount = smokeCount = session.tactical ? 0 : 2;
    _throwCooldown = _restock = flashRemaining = flashStrength =
        combatTextTime = 0;
    lastDamage = scoreAward = 0;
    headshot = false;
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
    _shotImpacts.clear();
    effectsRevision++;
    impactTime = 0;
    simulationLoop.reset();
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
    if (!dt.isFinite || dt <= 0) return;
    simulationLoop.advance(dt, _step);
    _hudTime += dt.clamp(0.0, simulationLoop.maxFrameDelta);
    if (_hudTime >= 1 / 15) {
      _hudTime = 0;
      _publish();
    }
  }

  void startDrill() {
    reset(tactical: false);
    drill.start();
    _publish();
  }

  void cycleFireMode() {
    if (state.phase != GamePhase.playing || buyOpen) return;
    if (weapon.cycleFireMode()) {
      input.fireRequested = false;
      _publish();
    }
  }

  void _step(double dt) {
    elapsed += dt;
    announcer.advance(dt);
    final previousRound = session.round;
    session.advance(dt);
    if (session.round != previousRound) {
      glass.reset(arena);
      campusCourse.reset();
      final spawn = level?.spawns.first;
      player.reset(spawn: spawn?.position, spawnYaw: spawn?.yaw ?? 0);
      _previousEye.setFrom(player.eye);
      pickups.clear();
      grenades.clear();
      regions?.reset();
      for (final target in targets) {
        target.hp = 100;
        target.respawn = target.flash = 0;
      }
      _syncInventory();
      weapon.bind(null);
      weapon.bind(session.player.weapons.firstOrNull);
      buyMessage = '';
      announcer.reset();
      _roundAnnounced = false;
      _rangeAlert = false;
      _returnFire = 2.5;
    }
    if (!controlsAllowed) {
      input.clear();
      player.velocity.x = player.velocity.z = 0;
      player.slideRemaining = 0;
      player.traversal.cancel();
    }
    glass.step(
      dt,
      arena,
      onTinkle: (at) => onSpatialSound?.call(SoundCue.glassTinkle, at),
    );
    for (final pickup in pickups) {
      final body = pickup.body;
      if (body == null) continue;
      final before = body.contacts;
      body.step(
        dt,
        arena.boxes,
        floorAt: arena.terrain.height,
        min: arena.min,
        max: arena.max,
      );
      if (body.contacts > before) {
        onSpatialSound?.call(SoundCue.weaponDrop, body.position);
      }
    }
    hurtTime = math.max(0, hurtTime - dt);
    feedback.step(dt);
    combatTextTime = math.max(0, combatTextTime - dt);
    flashRemaining = math.max(0, flashRemaining - dt);
    _throwCooldown = math.max(0, _throwCooldown - dt);
    if (_restock > 0) {
      _restock = math.max(0, _restock - dt);
      if (_restock == 0) {
        flashCount = smokeCount = 2;
      }
    }
    for (final grenade in grenades) {
      final old = grenade.detonated;
      final bounces = grenade.body.bounces;
      grenade.step(dt, arena.boxes, arena.terrain);
      if (grenade.body.bounces > bounces) {
        onSound?.call(
          grenade.type == GrenadeType.smoke
              ? SoundCue.smokeBounce
              : SoundCue.grenadeBounce,
        );
      }
      if (!old && grenade.detonated) {
        onSound?.call(
          grenade.type == GrenadeType.flash
              ? (grenade.id.isEven ? SoundCue.flashbang : SoundCue.flashbang2)
              : SoundCue.smoke,
        );
        if (grenade.type == GrenadeType.flash) {
          final strength = flashExposure(
            player.eye,
            aimForward,
            grenade.body.position,
            arena.boxes,
          );
          if (strength > 0) {
            flashStrength = math.max(flashStrength, strength);
            flashRemaining = math.max(flashRemaining, 2.7 * strength);
          }
        }
      }
    }
    grenades.removeWhere((grenade) => grenade.expired);
    hitMarker = math.max(0, hitMarker - dt);
    impactTime = math.max(0, impactTime - dt);
    final wasGrounded = player.grounded;
    final verticalSpeed = player.velocity.y;
    _previousEye.setFrom(player.eye);
    player.step(input, arena, dt);
    if (level == null) campusCourse.step(player.position, dt);
    for (final event
        in regions?.advance(
              player.position,
              listener: player.eye,
              radius: PlayerController.radius,
              height: player.bodyHeight,
            ) ??
            const <LevelTriggerEvent>[]) {
      if (event.trigger.message.isNotEmpty) {
        if (event.entering) {
          notice(event.trigger.message);
        } else if (state.notice == event.trigger.message) {
          notice('');
        }
      }
      onLevelTrigger?.call(event);
    }
    landingSpring.step(dt, 18);
    if (!wasGrounded && player.grounded && verticalSpeed < -1.5) {
      landingSpring.velocity += math.min(1.0, -verticalSpeed / 9.0) * 14.0;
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
    final firePressed = input.fireRequested;
    input.fireRequested = false;
    if ((input.firing || firePressed) &&
        !_lastTrigger &&
        weapon.ammo == 0 &&
        !weapon.reloading) {
      onSound?.call(SoundCue.empty);
    }
    _lastTrigger = input.firing;
    final wasReloading = weapon.reloading;
    final previousReload = weapon.reloadProgress;
    if (weapon.step(
      dt,
      trigger: input.firing && drill.phase != DrillPhase.complete,
      triggerPressed: firePressed && drill.phase != DrillPhase.complete,
    )) {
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
    _stepRangeThreat(dt);
    if (session.phase == RoundPhase.ended && !_roundAnnounced) {
      _roundAnnounced = true;
      announcer.finish(
        attackersWon:
            (session.roundWon ?? false) ==
            (session.player.team == CombatTeam.attackers),
      );
    }
    final previousPhase = drill.phase;
    drill.step(
      dt,
      () => (score: score, shots: shots, hits: hits, targets: destroyed),
    );
    if (previousPhase != drill.phase) _publish();
  }

  void _stepRangeThreat(double dt) {
    if (!session.tactical || session.phase != RoundPhase.live || !_rangeAlert) {
      return;
    }
    _returnFire -= dt;
    if (_returnFire > 0) return;
    _returnFire = 2.5;
    // Reactive range targets are stationary threats, not navigation bots.
    // Cover, terrain and smoke stop their line of sight.
    for (final target in targets) {
      if (!target.active) continue;
      final origin = target.position + Vector3(0, .3, 0);
      final ray = player.eye - origin;
      final distance = ray.length;
      if (distance > 28 || distance < .1) continue;
      final direction = ray / distance;
      if (arena.boxes.any((box) {
        final hit = box.rayDistance(origin, direction);
        return hit != null && hit < distance;
      })) {
        continue;
      }
      var blocked = false;
      for (var at = .2; at < distance; at += .3) {
        final point = origin + direction * at;
        if (point.y < arena.terrain.height(point.x, point.z) ||
            grenades.any(
              (g) =>
                  g.type == GrenadeType.smoke &&
                  g.detonated &&
                  (g.body.position + Vector3(0, 1, 0) - point).length < 3.3,
            )) {
          blocked = true;
          break;
        }
      }
      if (blocked) continue;
      target.flash = .12;
      onSound?.call(SoundCue.rifle);
      takeDamage(34);
      break;
    }
  }

  void _shoot() {
    if (session.tactical && !_rangeAlert) {
      _rangeAlert = true;
      notice(
        'Targets return fire after your first shot. Use cover; clear all targets to win.',
      );
    }
    shots++;
    var connected = false;
    for (var pellet = 0; pellet < weapon.type.pellets; pellet++) {
      final offset = weapon.type.spread;
      final x = (pellet % 3 - 1) * offset, y = (pellet ~/ 3 - 0.5) * offset;
      final direction = (aimForward + player.right * x + Vector3(0, y, 0))
          .normalized();
      connected = _traceShot(direction) || connected;
    }
    if (connected) hits++;
    feedback.fire(weapon.type, shots, input.aiming);
  }

  bool _traceShot(Vector3 direction) {
    final origin = player.eye;
    var nearest = 100.0;
    TrainingTarget? victim;
    var hitHead = false;
    ArenaBox? hitBox;
    var hitTerrain = false;
    for (final box in arena.boxes) {
      final distance = box.rayDistance(origin, direction);
      if (distance != null && distance < nearest) {
        nearest = distance;
        hitBox = box;
      }
    }
    for (var t = .2; t < nearest; t += .3) {
      final point = origin + direction * t;
      if (point.y < arena.terrain.height(point.x, point.z)) {
        var low = math.max(0.0, t - .3), high = t;
        for (var i = 0; i < 10; i++) {
          final middle = (low + high) * .5;
          final sample = origin + direction * middle;
          if (sample.y < arena.terrain.height(sample.x, sample.z)) {
            high = middle;
          } else {
            low = middle;
          }
        }
        nearest = (low + high) * .5;
        hitTerrain = true;
        break;
      }
    }
    for (final target in targets) {
      if (!target.active) continue;
      for (final zone
          in target.circular
              ? [(target.position, Vector3(.4, .4, .04), false)]
              : [
                  (target.position, Vector3(.29, .40, .04), false),
                  (
                    target.position + Vector3(0, .43, 0),
                    Vector3(.18, .20, .04),
                    true,
                  ),
                  (
                    target.position + Vector3(0, -.55, 0),
                    Vector3(.26, .35, .04),
                    false,
                  ),
                ]) {
        final inverse = Matrix3.rotationY(target.yaw).transposed();
        final o = inverse.transformed(origin - zone.$1), r = zone.$2;
        final localDirection = inverse.transformed(direction);
        final local = Vector3(o.x / r.x, o.y / r.y, o.z / r.z);
        final ray = Vector3(
          localDirection.x / r.x,
          localDirection.y / r.y,
          localDirection.z / r.z,
        );
        final a = ray.length2, b = local.dot(ray), c = local.length2 - 1;
        final d = b * b - a * c;
        if (d < 0) continue;
        final t = (-b - math.sqrt(d)) / a;
        if (t >= 0 && t < nearest) {
          nearest = t;
          victim = target;
          hitHead = zone.$3;
        }
      }
    }
    impact = victim != null || hitBox != null || hitTerrain
        ? origin + direction * nearest
        : null;
    impactTime = impact == null ? 0 : .12;
    if (impact case final point?) {
      final normal = victim != null
          ? -direction
          : hitTerrain
          ? arena.terrain.normal(point.x, point.z)
          : hitBox!.surfaceNormalAt(point);
      final surface = victim != null
          ? ImpactSurface.metal
          : hitTerrain
          ? (level == null ? ImpactSurface.stone : ImpactSurface.soil)
          : hitBox!.impactSurface;
      if (surface == ImpactSurface.glass &&
          hitBox != null &&
          glass.breakPane(arena, hitBox, point, direction)) {
        onSpatialSound?.call(SoundCue.glassBreak, point);
      }
      if (_shotImpacts.length == 32) _shotImpacts.removeAt(0);
      _shotImpacts.add(
        ShotImpact(
          ++_impactSequence,
          point,
          normal,
          surface,
          leavesMark:
              victim == null &&
              surface != ImpactSurface.glass &&
              surface != ImpactSurface.soil &&
              surface != ImpactSurface.rubber,
        ),
      );
    }
    if (victim == null) return false;
    final damage = weapon.type.damage * (hitHead ? 2 : 1);
    if (combatTextTime > .6) {
      lastDamage += damage;
      scoreAward += hitHead ? 25 : 10;
    } else {
      lastDamage = damage;
      scoreAward = hitHead ? 25 : 10;
    }
    combatTextTime = 1.0;
    headshot = hitHead;
    score += hitHead ? 25 : 10;
    hitMarker = 0.16;
    victim.flash = 0.12;
    victim.hp -= damage;
    if (victim.hp <= 0) {
      victim.respawn = session.tactical ? double.infinity : 2;
      if (session.tactical) {
        session.player.wallet.credit(300);
        if (targets.every((target) => !target.active)) {
          session.finishRound(true);
        }
      }
      destroyed++;
      final triggeredStreak = announcer.kill();
      score += 100;
      scoreAward += 100;
      onSound?.call(SoundCue.kill);
      if (!triggeredStreak && announcer.canPlayCallout) {
        if (hitHead) {
          onSound?.call(
            destroyed.isEven ? SoundCue.precisionKill : SoundCue.headshot,
          );
        } else if (destroyed % 2 == 0) {
          onSound?.call(
            destroyed % 4 == 0 ? SoundCue.tangoDown : SoundCue.enemyEliminated,
          );
        }
      }
    } else {
      onSound?.call(SoundCue.hit);
    }
    return true;
  }

  void _publish() => emit(
    state.copyWith(
      bannerTitle: announcer.current?.title ?? '',
      bannerSubtitle: announcer.currentSubtitle,
      bannerTime: announcer.remaining,
      roundBanner: announcer.current?.roundResult ?? false,
      bannerKind: announcer.current,
      bannerStreak: announcer.currentStreak,
      bannerSequence: announcer.sequence,
      health: session.player.vitals.health,
      armor: session.player.vitals.armor,
      helmet: session.player.vitals.helmet,
      money: session.player.wallet.balance,
      reserveAmmo: weapon.reserve,
      tactical: session.tactical,
      buyOpen: buyOpen,
      buyStatus: buyMessage.isNotEmpty
          ? buyMessage
          : session.purchases.access(purchaseContext) == PurchaseStatus.success
          ? 'Buy zone · equipment available'
          : session.purchases.access(purchaseContext).message,
      hurtTime: hurtTime,
      roundLabel: session.tactical
          ? 'ROUND ${session.round} · ${session.phase.name.toUpperCase()} · ${session.remaining.ceil()}s · ${session.won} W / ${session.lost} L'
          : '',
      score: score,
      lastDamage: lastDamage,
      scoreAward: scoreAward,
      headshot: headshot,
      combatTextTime: combatTextTime,
      flashOpacity: (flashRemaining / .8).clamp(0.0, 1.0) * flashStrength,
      smokeOpacity:
          grenades.any(
            (g) =>
                g.type == GrenadeType.smoke &&
                g.detonated &&
                (g.body.position + Vector3(0, 1, 0) - player.eye).length < 3.3,
          )
          ? .68
          : 0,
      flashCount: flashCount,
      smokeCount: smokeCount,
      hits: hits,
      shots: shots,
      destroyed: destroyed,
      ammo: weapon.ammo,
      weapon: weapon.type,
      fireMode: weapon.fireMode == FireMode.automatic ? 'AUTO' : 'SEMI',
      reloading: weapon.reloading,
      aiming: input.aiming,
      sliding: player.sliding,
      reloadProgress: weapon.reloadProgress,
      hitMarker: hitMarker,
      crosshairSpread:
          (weapon.recoil * 0.85 +
                  (player.horizontalSpeed / 7.0) * 0.45 +
                  (player.grounded ? 0.0 : 0.65))
              .clamp(0.0, 2.2),
      elapsed: elapsed,
      pickupPrompt: nearbyPickup == null
          ? ''
          : 'F  TAKE ${nearbyPickup!.type.label}  /  ${nearbyPickup!.ammo} ROUNDS',
      slots: inventory.map((type) => type.label).toList(),
    ),
  );
}
