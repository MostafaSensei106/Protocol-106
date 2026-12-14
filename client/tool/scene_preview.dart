// A native preview for inspecting the environment and weapon animations.
// flutter run -d linux --enable-flutter-gpu -t tool/scene_preview.dart
import 'dart:io';
import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_scene/scene.dart';
import 'package:protocol106_client/core/config/app_config.dart';
import 'package:protocol106_client/game/session/game_launch.dart';
import 'package:protocol106_client/core/rendering/sky_clock.dart';
import 'package:protocol106_client/core/levels/level_loader.dart';
import 'package:protocol106_client/core/settings/game_settings.dart';
import 'package:protocol106_client/core/settings/settings_cubit.dart';
import 'package:protocol106_client/features/training/game/training_cubit.dart';
import 'package:protocol106_client/features/training/game/training_grenade.dart';
import 'package:protocol106_client/features/training/game/training_scene.dart';
import 'package:protocol106_client/features/training/game/training_state.dart';
import 'package:vector_math/vector_math.dart' as vm;
import 'package:protocol106_client/features/training/game/weapon_state.dart';
import 'package:protocol106_client/features/training/presentation/training_hud.dart';
import 'package:protocol106_client/features/training/presentation/buy_menu.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final game = TrainingCubit();
  final mapId = Platform.environment['P106_PREVIEW_MAP'];
  final manifest = mapId == null
      ? AppConfig.levelManifest
      : GameMap.catalog.firstWhere((map) => map.id == mapId).manifest;
  if (manifest.isNotEmpty) {
    game.configureLevel(await LevelLoader().load(manifest));
  }
  final world = TrainingScene(game);
  await world.load();
  if (const bool.fromEnvironment('ECONOMY_CAPTURE')) game.startTacticalRange();
  game.start();
  if (!game.session.tactical) game.weapon.ammo = 12;
  if (const bool.fromEnvironment('MAP_CAPTURE')) {
    game.weapon.switchTo(WeaponType.unarmed);
  }
  debugPrint(
    'SCENE_PREVIEW_READY ${game.level?.id ?? 'forest'} SURFACES ${world.surfaceBindingCount}',
  );
  runApp(
    BlocProvider(
      create: (_) => SettingsCubit(),
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: Preview(game: game, world: world),
      ),
    ),
  );
}

class Preview extends StatefulWidget {
  const Preview({super.key, required this.game, required this.world});
  final TrainingCubit game;
  final TrainingScene world;
  @override
  State<Preview> createState() => _PreviewState();
}

class _PreviewState extends State<Preview> {
  var index = 0;
  final captureKey = GlobalKey();
  final captured = <String>{};
  double age = 0;
  final frameTimes = <double>[];
  var waterCpuTotalMicros = 0;
  var waterCpuSamples = 0;
  bool finished = false;
  bool _showScene = true;
  Future<void> _finishCapture() async {
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted) return;
    setState(() => _showScene = false);
    await WidgetsBinding.instance.endOfFrame;
    await SystemNavigator.pop();
  }

  static const lampCapture = bool.fromEnvironment('LAMP_CAPTURE');
  static const mapCapture = bool.fromEnvironment('MAP_CAPTURE');
  static const waterCapture = bool.fromEnvironment('WATER_CAPTURE');
  static const economy = bool.fromEnvironment('ECONOMY_CAPTURE');
  bool _economyCapturing = false;
  void _economyPreview(double dt) {
    if (_economyCapturing) return;
    age += dt.clamp(0, .1);
    if (age > 1 && captured.add('economy_open')) widget.game.setBuyOpen(true);
    if (age > 2 && captured.add('economy_purchase')) {
      final result = widget.game.buy('native-flash', 'flash');
      if (!result.applied || widget.game.session.player.wallet.balance != 600) {
        throw StateError('Native purchase failed');
      }
      _economyCapturing = true;
      unawaited(
        captureFrame('economy_shop')
            .whenComplete(() => _economyCapturing = false),
      );
    }
    if (age > 4 && captured.add('economy_close')) widget.game.setBuyOpen(false);
    if (age > 5 && captured.add('economy_hud')) {
      _economyCapturing = true;
      unawaited(
        captureFrame('economy_hud')
            .whenComplete(() => _economyCapturing = false),
      );
    }
    if (age > 7 && !finished) {
      finished = true;
      debugPrint(
        'ECONOMY_NATIVE_PASSED money=${widget.game.state.money} flash=${widget.game.state.flashCount}',
      );
      unawaited(_finishCapture());
    }
  }

  static const capture = bool.fromEnvironment('CAPTURE_SCENE');
  static const combat = bool.fromEnvironment('COMBAT_PREVIEW');
  static const graphics = bool.fromEnvironment('GRAPHICS_CAPTURE');
  static const skyCapture = bool.fromEnvironment('SKY_CAPTURE');
  static const movement = bool.fromEnvironment('MOVEMENT_CAPTURE');
  static const animation = bool.fromEnvironment('ANIMATION_CAPTURE');
  static const animationWeapon = int.fromEnvironment(
    'ANIMATION_WEAPON',
    defaultValue: -1,
  );
  int _animationStage = -1;
  bool _animationCapturing = false;
  void _animationPreview(double dt) {
    if (!_animationCapturing) age += dt.clamp(0, .1);
    final stage = animationWeapon >= 0
        ? animationWeapon.clamp(0, 5)
        : (age / 8).floor().clamp(0, 5);
    final moment = ((age % 8) / 2).floor().clamp(0, 3);
    const weapons = [
      WeaponType.rifle,
      WeaponType.pistol,
      WeaponType.carbine,
      WeaponType.smg,
      WeaponType.shotgun,
      WeaponType.sniper,
    ];
    final game = widget.game;
    if (stage != _animationStage) {
      _animationStage = stage;
      game.input.clear();
      game.weapon.switchTo(weapons[stage], rounds: 2);
      game.player.reset(spawn: vm.Vector3(0, 0, -8));
      _previewSettings = const GameSettings(
        adaptiveQuality: false,
        weaponSway: .65,
      );
    }
    game.input.aiming = moment == 1;
    game.input.firing = false;
    // Hold each QA pose while its GPU image is captured. Gameplay clocks and
    // foley are tested separately; async readback must not relabel a later pose.
    game.weapon.reloadRemaining = moment == 2
        ? game.weapon.type.reloadSeconds * .55
        : 0;
    final label =
        'animation_${weapons[stage].name}_${['hip', 'ads', 'reload', 'settled'][moment]}';
    if (age % 2 > 1.2 && captured.add(label)) {
      _animationCapturing = true;
      unawaited(
        captureFrame(label)
            .catchError((Object error) {
              debugPrint('ANIMATION_CAPTURE_FAILED $label: $error');
            })
            .whenComplete(() => _animationCapturing = false),
      );
    }
    if (age > (animationWeapon >= 0 ? 8 : 48) && !finished) {
      finished = true;
      unawaited(_finishCapture());
    }
  }

  int _movementStage = -1;
  void _movementPreview(double dt) {
    age += dt.clamp(0, .1);
    final stage = (age / 4).floor().clamp(0, 3);
    final local = age % 4;
    final labels = ['mantle', 'vault', 'cancel', 'jump'];
    final game = widget.game;
    if (stage != _movementStage) {
      _movementStage = stage;
      game.input.clear();
      game.player.reset(
        spawn: stage == 1
            ? vm.Vector3(-3, 0, -6.2)
            : stage == 3
            ? vm.Vector3(0, 0, -6)
            : vm.Vector3(3, 0, .3),
      );
      game.player.pitch = -.1;
      _previewSettings = const GameSettings(
        adaptiveQuality: false,
        weaponSway: 0,
      );
    }
    game.input.forward = local < .3 ? 1 : 0;
    if (local > .15 && captured.add('start_${labels[stage]}')) {
      game.input.jumpRequested = true;
    }
    if (stage == 2 && local > .3) game.input.crouch = true;
    for (final at in [.28, 1.2]) {
      final label = 'movement_${labels[stage]}_$at';
      if (local > at && captured.add(label)) {
        debugPrint(
          '$label STATE ${game.player.locomotion.state.name} '
          'POSITION ${game.player.position} CLEAR ${game.player.body.canOccupy(game.arena.boxes, game.player.bodyHeight)}',
        );
        unawaited(captureFrame(label));
      }
    }
    if (age > 16 && !finished) {
      finished = true;
      unawaited(_finishCapture());
    }
  }

  int _skyStage = -1;
  void _skyPreview(double dt) {
    age += dt.clamp(0, .1);
    final stage = animationWeapon >= 0
        ? animationWeapon.clamp(0, 5)
        : (age / 8).floor().clamp(0, 5);
    if (stage != _skyStage) {
      _skyStage = stage;
      final preset = SkyPreset.values[stage];
      _previewSettings = const GameSettings().copyWith(
        skyPreset: preset,
        timeOfDay: preset.hour,
        adaptiveQuality: false,
        weaponSway: 0,
        fogEnabled: false,
        cloudSpeed: 3,
      );
      widget.game.player.pitch = stage == 5 ? -.1 : .35;
    }
    final label = 'sky_${SkyPreset.values[stage].name}';
    for (final at in [4, 7]) {
      if (age % 8 > at && captured.add('${label}_$at')) {
        unawaited(captureFrame('${label}_$at'));
      }
    }
    if (age > 48 && !finished) {
      finished = true;
      unawaited(_finishCapture());
    }
  }

  var _graphicsStage = -1;
  GameSettings _previewSettings = const GameSettings();
  Future<void> captureFrame(String label) async {
    await WidgetsBinding.instance.endOfFrame;
    final boundary =
        captureKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
    if (boundary == null) return;
    final image = await boundary.toImage(pixelRatio: 1);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    await Directory('/tmp/protocol106-captures').create(recursive: true);
    await File('/tmp/protocol106-captures/$label.png')
        .writeAsBytes(data!.buffer.asUint8List());
    image.dispose();
    debugPrint(
      'CAPTURED $label VISIBILITY ${widget.world.visibilityStats} '
      'ARMS ${widget.world.armsMeshCount} JOINTS ${widget.world.armsJointCount} '
      'RIG ${widget.world.armsWeapon} WRIST ${widget.world.leftWristPosition}',
    );
  }

  void _graphicsPreview(double dt) {
    age += dt.clamp(0, .1);
    final stage = (age / 6).floor().clamp(0, 4);
    if (stage != _graphicsStage) {
      _graphicsStage = stage;
      final cubit = context.read<SettingsCubit>();
      unawaited(
        cubit.applyPreset(
          [
            GraphicsPreset.low,
            GraphicsPreset.balanced,
            GraphicsPreset.high,
            GraphicsPreset.high,
            GraphicsPreset.high,
          ][stage],
        ),
      );
      _previewSettings = cubit.state.copyWith(
        adaptiveQuality: false,
        screenReflections: stage == 3,
        globalIllumination: stage == 4,
        weaponSway: 0,
      );
      unawaited(cubit.update(_previewSettings));
      widget.game.player.yaw = .16;
      widget.game.player.pitch = -.1;
    }
    final label =
        'graphics_${widget.game.level?.id ?? 'forest'}_${['low', 'balanced', 'high', 'high_ssr', 'high_gi'][stage]}';
    if (age % 6 > 3.5 && captured.add(label)) {
      unawaited(
        captureFrame(label).catchError((Object error) {
          debugPrint('GRAPHICS_CAPTURE_FAILED $label: $error');
        }),
      );
    }
    if (age > 30 && !finished) {
      finished = true;
      unawaited(_finishCapture());
    }
  }

  void _combatPreview() {
    final game = widget.game;
    void once(String key, void Function() action) {
      if (captured.add(key)) action();
    }

    void snap(double x, double z, double yaw, double pitch) {
      game.player.position.setValues(x, game.arena.terrain.height(x, z), z);
      game.player.velocity.setZero();
      game.player.yaw = yaw;
      game.player.pitch = pitch;
    }

    void shot(String key) {
      once(key, () => captureFrame(key));
    }

    if (age < 1.5) {
      game.player.pitch = math.atan2(
        game.targets.first.position.y - game.player.eye.y,
        game.targets.first.position.z - game.player.eye.z,
      );
      game.input.firing = age > .5;
      if (age > 1.1) shot('combat_damage');
    } else {
      game.input.firing = false;
    }
    if (age > 2) once('do_reload', game.reload);
    if (age > 3.1) shot('combat_reload');
    if (age > 5) once('do_smoke', () => game.throwGrenade(GrenadeType.smoke));
    if (age > 6) {
      once('do_flash', () {
        game.player.pitch = -.65;
        game.throwGrenade(GrenadeType.flash);
      });
    }
    if (age > 7.8) shot('combat_flash');
    if (age > 8.5 && age < 12) game.player.pitch = 0;
    if (age > 10) shot('combat_smoke');
    if (age > 12) once('at_river', () => snap(16, 0, .9, -.12));
    if (age > 14) shot('terrain_river');
    if (age > 16) once('at_cabin', () => snap(-17, -18, -.5, .08));
    if (age > 18) shot('terrain_cabin');
    if (age > 20) once('at_hill', () => snap(-32, -2, .65, -.12));
    if (age > 22) shot('terrain_hill');
    if (age > 24 && !finished) {
      finished = true;
      unawaited(_finishCapture());
    }
  }

  @override
  Widget build(BuildContext context) => Focus(
    autofocus: true,
    onKeyEvent: (_, event) {
      if (event is! KeyDownEvent) return KeyEventResult.ignored;
      if (event.logicalKey == LogicalKeyboardKey.keyR) widget.game.reload();
      if (event.logicalKey == LogicalKeyboardKey.keyN) {
        index = (index + 1) % 6;
        widget.game.weapon.switchTo(WeaponType.values[index], rounds: 2);
      }
      if (event.logicalKey == LogicalKeyboardKey.keyF) {
        widget.game.player.position.setValues(16, 0, -10);
      }
      return KeyEventResult.handled;
    },
    child: RepaintBoundary(
      key: captureKey,
      child: Stack(
        children: [
          if (_showScene)
            SceneView(
              widget.world.scene,
              cameraBuilder: (_) => widget.world.camera(_previewSettings),
              onTick: (_, dt) {
                if (finished) return;
                if (lampCapture || mapCapture || waterCapture) {
                  age += dt.clamp(0, .1);
                  if (age > 3 && !finished) {
                    finished = true;
                    if (waterCapture && waterCpuSamples > 0) {
                      debugPrint(
                        'WATER_FFT_CPU_US average=${waterCpuTotalMicros ~/ waterCpuSamples} peak=${widget.world.waterPeakUpdateMicros}',
                      );
                    }
                    unawaited(
                      captureFrame(
                        lampCapture
                            ? 'night_lamps'
                            : waterCapture
                            ? 'fft_water_range'
                            : 'map_${widget.game.level?.id ?? 'range_106'}',
                      ).then((_) => _finishCapture()),
                    );
                  }
                } else if (economy) {
                  _economyPreview(dt);
                } else if (animation) {
                  _animationPreview(dt);
                } else if (movement) {
                  _movementPreview(dt);
                } else if (skyCapture) {
                  _skyPreview(dt);
                } else if (graphics) {
                  _graphicsPreview(dt);
                } else if (capture) {
                  age += dt.clamp(0, .1);
                  if (age > 2 && dt > 0 && dt < 1) frameTimes.add(dt * 1000);
                  if (combat) {
                    _combatPreview();
                  } else {
                    final next = (age / 8).floor().clamp(0, 5);
                    if (next != index) {
                      index = next;
                      widget.game.weapon.switchTo(
                        WeaponType.values[index],
                        rounds: 2,
                      );
                    }
                    final local = age % 8;
                    if (local > 3 &&
                        local < 3.3 &&
                        !widget.game.weapon.reloading) {
                      widget.game.reload();
                    }
                    final label = '${index}_${local < 3 ? 'hold' : 'reload'}';
                    if (((local > 1.5 && local < 2) ||
                            (local > 4.3 && local < 4.8)) &&
                        captured.add(label)) {
                      captureFrame(label);
                    }
                    if (age > 48) {
                      widget.game.player.position.setValues(18, 0, -14);
                      widget.game.player.yaw = .3;
                      if (age > 50 && captured.add('forest_close')) {
                        captureFrame('forest_close');
                      }
                    }
                    if (age > 52 && !finished) {
                      finished = true;
                      frameTimes.sort();
                      if (frameTimes.isNotEmpty) {
                        debugPrint(
                          'SCENE_FRAME_MS median=${frameTimes[frameTimes.length ~/ 2].toStringAsFixed(2)} p95=${frameTimes[(frameTimes.length * .95).floor()].toStringAsFixed(2)}',
                        );
                      }
                      unawaited(_finishCapture());
                    }
                  }
                }
                widget.game.advance(dt);
                if (lampCapture) {
                  _previewSettings = const GameSettings(
                    graphicsPreset: GraphicsPreset.high,
                    timeOfDay: 18.4,
                    fogEnabled: false,
                    adaptiveQuality: false,
                    weaponSway: 0,
                  );
                  widget.game.player.position.setValues(12, 4, -9);
                  widget.game.player.yaw = -.95;
                  widget.game.player.pitch = -.4;
                } else if (waterCapture) {
                  widget.game.player.position.setValues(25, -1.8, 0);
                  widget.game.player.yaw = .04;
                  widget.game.player.pitch = -.025;
                } else if (mapCapture) {
                  final game = widget.game;
                  final at = game.level?.id;
                  if (at == 'parking_deck') {
                    game.player.position.setValues(-15, 3.3, -7);
                    game.player.yaw = .95;
                    game.player.pitch = -.16;
                  } else if (at == 'hill_town') {
                    game.player.position.setValues(0, 1.3, -8);
                    game.player.yaw = .1;
                    game.player.pitch = -.05;
                  } else if (at == 'loading_depot') {
                    game.player.position.setValues(5, 2.1, -8);
                    game.player.yaw = -.5;
                    game.player.pitch = -.12;
                  } else if (at == 'de_dust2') {
                    game.player.position.setValues(0, 0, 0);
                    game.player.yaw = 0;
                    game.player.pitch = -0.05;
                  } else {
                    game.player.position.setValues(-2, 1, -7);
                    game.player.yaw = .13;
                    game.player.pitch = .035;
                  }
                }
                widget.world.update(
                  dt,
                  _previewSettings,
                  aspectRatio: MediaQuery.sizeOf(context).aspectRatio,
                );
                if (waterCapture && age > 0.5) {
                  waterCpuTotalMicros += widget.world.waterUpdateMicros;
                  waterCpuSamples++;
                }
              },
            ),
          if (!mapCapture && !waterCapture)
            BlocBuilder<TrainingCubit, TrainingState>(
              bloc: widget.game,
              builder: (_, state) => Stack(
                children: [
                  TrainingHud(state: widget.game.state, onPause: () {}),
                  if (state.buyOpen)
                    BuyMenu(
                      game: widget.game,
                      onClose: () => widget.game.setBuyOpen(false),
                    ),
                ],
              ),
            ),
        ],
      ),
    ),
  );

  @override
  void dispose() {
    widget.world.dispose();
    widget.game.close();
    super.dispose();
  }
}
