// Built once in profile; tool/run_benchmarks.py runs each case in a fresh process.
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_scene/scene.dart';
import 'package:protocol106_client/core/diagnostics/frame_metrics.dart';
import 'package:protocol106_client/core/rendering/game_scene_space.dart';
import 'package:protocol106_client/core/settings/game_settings.dart';
import 'package:protocol106_client/core/settings/settings_cubit.dart';
import 'package:protocol106_client/features/training/game/training_cubit.dart';
import 'package:protocol106_client/features/training/game/training_grenade.dart';
import 'package:protocol106_client/features/training/game/training_scene.dart';
import 'package:protocol106_client/features/training/game/training_state.dart';
import 'package:protocol106_client/features/training/game/weapon_state.dart';
import 'package:protocol106_client/features/training/presentation/training_hud.dart';
import 'package:vector_math/vector_math.dart' as vm;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  FlutterScene.ensureInitialized();
  final scenario =
      Platform.environment['P106_BENCHMARK_SCENARIO'] ?? 'stationary';
  const scenarios = [
    'minimal',
    'stationary',
    'route',
    'no_shadows',
    'frozen_sky',
    'no_hud',
    'effects',
    'smoke',
  ];
  if (!scenarios.contains(scenario)) {
    throw ArgumentError('Unknown scenario: $scenario');
  }
  final game = TrainingCubit();
  final watch = Stopwatch()..start();
  await Scene.initializeStaticResources();
  TrainingScene? world;
  late final Scene scene;
  if (scenario == 'minimal') {
    scene = Scene();
    GameSceneSpace.configure(scene);
    scene.add(
      Node(
        mesh: Mesh(
          CuboidGeometry(vm.Vector3.all(1)),
          PhysicallyBasedMaterial(),
        ),
      )..position = vm.Vector3(0, 1, 3),
    );
  } else {
    world = TrainingScene(game);
    await world.load();
    scene = world.scene;
  }
  final settings = const GameSettings().copyWith(
    adaptiveQuality: false,
    dayCycle: false,
    weaponSway: 0,
    shadows: scenario != 'no_shadows',
  );
  world?.applySettings(settings);
  if (scenario == 'frozen_sky') {
    world!.skyUpdatesEnabled = false;
    scene.skyEnvironment?.refresh = SkyEnvironmentRefresh.manual;
  }
  game.start();
  runApp(
    BlocProvider(
      create: (_) => SettingsCubit(),
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: Benchmark(
          game: game,
          world: world,
          scene: scene,
          scenario: scenario,
          settings: settings,
          loadMs: watch.elapsedMicroseconds / 1000,
        ),
      ),
    ),
  );
}

class Benchmark extends StatefulWidget {
  const Benchmark({
    super.key,
    required this.game,
    required this.world,
    required this.scene,
    required this.scenario,
    required this.settings,
    required this.loadMs,
  });
  final TrainingCubit game;
  final TrainingScene? world;
  final Scene scene;
  final String scenario;
  final GameSettings settings;
  final double loadMs;
  @override
  State<Benchmark> createState() => _BenchmarkState();
}

class _BenchmarkState extends State<Benchmark> {
  final _metrics = FrameMetrics();
  final _clock = Stopwatch();
  final _updateWatch = Stopwatch();
  final _boundary = GlobalKey();
  final _checks = <String, Object>{};
  final _actions = <String>{};
  final _captures = <Future<void>>[];
  late final double _warmup, _duration;
  int? _startFrameUs, _endFrameUs;
  double? _startedAt;
  int _measuredSteps = 0;
  double _measuredDropped = 0;
  bool _done = false, _showScene = true;
  double _lastUtility = -10;

  @override
  void initState() {
    super.initState();
    double seconds(String key, double fallback) {
      final value =
          double.tryParse(Platform.environment[key] ?? '') ?? fallback;
      if (!value.isFinite || value <= 0) {
        throw ArgumentError('$key must be positive');
      }
      return value;
    }

    _warmup = seconds('P106_BENCHMARK_WARMUP', 10);
    _duration = seconds('P106_BENCHMARK_SECONDS', 60);
    SchedulerBinding.instance.addTimingsCallback(_timings);
    widget.game.simulationLoop.onStepMeasured = (us) {
      if (_startFrameUs != null && !_done) {
        _metrics.series['simulationTickMs']!.add(us / 1000);
      }
    };
  }

  void _timings(List<ui.FrameTiming> timings) {
    final start = _startFrameUs;
    if (start == null) return;
    for (final timing in timings) {
      final frame = timing.timestampInMicroseconds(ui.FramePhase.buildStart);
      if (frame < start || (_endFrameUs != null && frame >= _endFrameUs!)) {
        continue;
      }
      _metrics.series['flutterUiMs']!.add(
        timing.buildDuration.inMicroseconds / 1000,
      );
      _metrics.series['flutterRasterMs']!.add(
        timing.rasterDuration.inMicroseconds / 1000,
      );
    }
  }

  void _once(String id, void Function() action) {
    if (_actions.add(id)) action();
  }

  void _smoke(double t) {
    final game = widget.game;
    game.input.firing = (t > 1 && t < 2) || (t > 8 && t < 9);
    game.input.aiming = t > 5 && t < 7;
    if (t > 2) _once('rifle_reload', game.reload);
    if (t > 7) _once('pistol', () => game.weapon.switchTo(WeaponType.pistol));
    if (t > 9) _once('pistol_reload', game.reload);
    for (final stage in {
      'rifle_hip': 1.5,
      'rifle_ads': 5.5,
      'pistol_hip': 7.5,
      'pistol_reload': 9.7,
    }.entries) {
      if (t > stage.value) {
        _once(stage.key, () => _captures.add(_capture(stage.key)));
      }
    }
    if (t > 12) {
      _once('pause', () {
        game.pause();
        widget.world?.setPaused(true);
        final steps = game.simulationLoop.totalSteps;
        final position = game.player.position.clone();
        game.advance(10);
        if (steps != game.simulationLoop.totalSteps ||
            position != game.player.position) {
          throw StateError('Pause advanced gameplay');
        }
        _checks['pausePreservesSimulation'] = true;
      });
    }
    if (t > 13) {
      _once('resume', () {
        game.start();
        widget.world?.setPaused(false);
        _checks['resume'] = game.state.phase == GamePhase.playing;
      });
    }
    if (t > 14) {
      _once('reset', () {
        game.reset();
        game.start();
        _checks['reset'] =
            game.weapon.ammo == WeaponType.rifle.magazine &&
            game.state.phase == GamePhase.playing;
      });
    }
    if (t > 15) {
      _once('pick', () {
        final fixture = Node(
          name: 'smoke pick fixture',
          mesh: Mesh(
            CuboidGeometry(vm.Vector3.all(.1)),
            PhysicallyBasedMaterial(),
          ),
        )..position = game.player.eye + game.player.forward * 1.5;
        widget.scene.add(fixture);
        final hit = widget.scene.raycast(
          GameSceneSpace.ray(game.player.eye, game.player.forward),
          maxDistance: 2,
          where: (node) => identical(node, fixture),
        );
        widget.scene.root.remove(fixture);
        _checks['sceneRaycast'] = identical(hit?.node, fixture);
      });
    }
    if (t > 16 && t < 18) game.input.forward = 1;
    if (t >= 18) game.input.forward = 0;
    if (t > 17) _once('jump', () => game.input.jumpRequested = true);
    game.input.crouch = t > 19 && t < 20;
  }

  void _tick(Duration _, double dt) {
    if (_done) return;
    if (!_clock.isRunning) _clock.start();
    final elapsed = _clock.elapsedMicroseconds / 1e6;
    if (elapsed >= _warmup && _startedAt == null) {
      _startedAt = elapsed;
      _startFrameUs =
          SchedulerBinding.instance.currentSystemFrameTimeStamp.inMicroseconds;
    }
    final measuring = _startedAt != null;
    final t = measuring ? elapsed - _startedAt! : elapsed;
    final game = widget.game;
    if (widget.scenario == 'route') {
      // A fixed camera orbit, not frame-count-dependent input or a collision test.
      game.player.position.setValues(
        4 * math.sin(t * .12),
        game.arena.terrain.height(
          4 * math.sin(t * .12),
          -8 + 3 * math.cos(t * .12),
        ),
        -8 + 3 * math.cos(t * .12),
      );
      game.player.yaw = .25 * math.sin(t * .2);
    }
    if (widget.scenario == 'effects') {
      game.input.firing = t % 4 < 3;
      if (game.weapon.ammo == 0 && !game.weapon.reloading) game.reload();
      if (t - _lastUtility > 8) {
        game.throwGrenade(GrenadeType.smoke);
        game.throwGrenade(GrenadeType.flash);
        _lastUtility = t;
      }
    }
    if (widget.scenario == 'smoke' && measuring) _smoke(t);
    final previousSteps = game.simulationLoop.totalSteps;
    final previousDropped = game.simulationLoop.droppedSeconds;
    game.advance(dt);
    if (measuring) {
      final steps = game.simulationLoop.totalSteps - previousSteps;
      _measuredSteps += steps;
      _measuredDropped += game.simulationLoop.droppedSeconds - previousDropped;
      _metrics.series['simulationStepsPerFrame']!.add(steps);
    }
    _updateWatch
      ..reset()
      ..start();
    widget.world?.update(
      dt,
      widget.settings,
      aspectRatio: MediaQuery.sizeOf(context).aspectRatio,
    );
    _updateWatch.stop();
    if (measuring) {
      _metrics.series['sceneUpdateMs']!.add(
        _updateWatch.elapsedMicroseconds / 1000,
      );
      final frame = widget.scene.renderStats.latest;
      if (frame != null &&
          frame.timestampMicros >=
              DateTime.now().microsecondsSinceEpoch - (t * 1e6).round()) {
        _metrics.recordRender(frame);
      }
    }
    if (measuring && t >= _duration) {
      _done = true;
      _endFrameUs =
          SchedulerBinding.instance.currentSystemFrameTimeStamp.inMicroseconds;
      unawaited(_finish(t));
    }
  }

  Future<void> _capture(String name) async {
    final path = Platform.environment['P106_BENCHMARK_OUTPUT'];
    if (path == null) return;
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted) return;
    final boundary =
        _boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: 1);
    try {
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      await File('${path.replaceAll('.json', '')}-$name.png')
          .writeAsBytes(bytes!.buffer.asUint8List());
    } finally {
      image.dispose();
    }
  }

  Future<void> _finish(double measuredSeconds) async {
    try {
      // Flutter delivers FrameTiming in batches; admit only timestamps in the window.
      await Future<void>.delayed(const Duration(seconds: 2));
      await Future.wait(_captures);
      _metrics.requireMeasurements();
      if (Platform.environment['P106_BENCHMARK_CAPTURE'] == '1') {
        await _capture('scene');
      }
      if (!mounted) return;
      if (widget.scenario == 'smoke') {
        _checks['stanceClearance'] = widget.game.player.body.canOccupy(
          widget.game.arena.boxes,
          widget.game.player.bodyHeight,
        );
        if (_checks.length != 5 ||
            _checks.values.any((value) => value != true)) {
          throw StateError('Native smoke checks failed: $_checks');
        }
      }
      final view = View.of(context);
      final metadata = jsonDecode(
        Platform.environment['P106_BENCHMARK_METADATA'] ?? '{}',
      ) as Map;
      final result = {
        'schemaVersion': 1,
        'scenario': widget.scenario,
        'capturedAt': DateTime.now().toUtc().toIso8601String(),
        'buildMode': kProfileMode
            ? 'profile'
            : kReleaseMode
            ? 'release'
            : 'debug',
        'scene': widget.scenario == 'minimal'
            ? 'single_cube_with_training_simulation'
            : 'range_106',
        'metadata': metadata,
        'settings': widget.settings.toJson(),
        'resolution': {
          'physicalWidth': view.physicalSize.width,
          'physicalHeight': view.physicalSize.height,
          'devicePixelRatio': view.devicePixelRatio,
          'renderScale': widget.scene.renderScale,
          'views': [
            for (final item in widget.scene.renderStats.latest!.views)
              {'width': item.width, 'height': item.height},
          ],
        },
        'warmupSeconds': _warmup,
        'measuredSeconds': measuredSeconds,
        'loadMs': widget.loadMs,
        'simulationSteps': _measuredSteps,
        'droppedSimulationMs': _measuredDropped * 1000,
        'processRssBytes': ProcessInfo.currentRss,
        'processMaxRssBytes': ProcessInfo.maxRss,
        'metrics': _metrics.toJson(),
        'smokeChecks': _checks,
        'audio': 'disabled to isolate simulation, scene and HUD',
        'percentileMethod':
            'nearest-rank; at most 20000 retained samples per metric',
      };
      final path =
          Platform.environment['P106_BENCHMARK_OUTPUT'] ??
          '/tmp/p106-benchmark.json';
      await File(path).writeAsString(
        '${const JsonEncoder.withIndent('  ').convert(result)}\n',
      );
      stdout.writeln('BENCHMARK_COMPLETE $path');
      if (!mounted) return;
      setState(() => _showScene = false);
      await WidgetsBinding.instance.endOfFrame;
      widget.world?.dispose();
      if (widget.world == null) widget.scene.dispose();
      await widget.game.close();
      await SystemNavigator.pop();
    } catch (error, stack) {
      stderr.writeln('BENCHMARK_FAILED $error\n$stack');
      exit(1);
    }
  }

  @override
  void dispose() {
    SchedulerBinding.instance.removeTimingsCallback(_timings);
    widget.game.simulationLoop.onStepMeasured = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    key: _boundary,
    child: Stack(
      fit: StackFit.expand,
      children: [
        if (_showScene)
          SceneView(
            widget.scene,
            maxFrameRate: widget.settings.frameRateLimit.toDouble(),
            cameraBuilder: (_) =>
                widget.world?.camera(widget.settings) ??
                GameSceneSpace.camera(
                  eye: widget.game.renderEye,
                  direction: widget.game.renderAimForward(smooth: false),
                  up: vm.Vector3(0, 1, 0),
                  fovRadiansY: math.pi / 3,
                ),
            onTick: _tick,
          ),
        if (widget.scenario != 'no_hud' && widget.scenario != 'minimal')
          BlocBuilder<TrainingCubit, TrainingState>(
            bloc: widget.game,
            builder: (_, state) => TrainingHud(state: state, onPause: () {}),
          ),
      ],
    ),
  );
}
