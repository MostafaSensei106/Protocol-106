import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter3d_pointer_lock/flutter3d_pointer_lock.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_scene/scene.dart';

import '../../../core/audio/game_audio.dart';
import '../../../core/config/app_config.dart';
import '../../../core/input/pointer_capture.dart';
import '../../../core/input/game_actions.dart';
import '../../../core/levels/level_loader.dart';
import '../../../core/settings/game_settings.dart';
import '../../../core/settings/settings_cubit.dart';
import '../../../game/session/game_launch.dart';
import '../../../widgets/game_button.dart';
import '../../../widgets/game_layout.dart';
import '../game/training_cubit.dart';
import '../game/facility_layout.dart';
import '../game/training_grenade.dart';
import '../game/training_scene.dart';
import '../game/training_state.dart';
import '../game/weapon_state.dart';
import 'buy_menu.dart';
import 'render_performance_overlay.dart';
import 'touch_controls.dart';
import 'training_hud.dart';
import 'campus_overview.dart';
import 'training_menu.dart';

class TrainingPage extends StatefulWidget {
  const TrainingPage({super.key, this.launch});
  final GameLaunch? launch;
  @override
  State<TrainingPage> createState() => _TrainingPageState();
}

class _TrainingPageState extends State<TrainingPage> {
  final _game = TrainingCubit();
  final _focus = FocusNode();
  final _audio = GameAudio();
  TrainingScene? _world;
  PointerLock? _pointer;
  StreamSubscription<CaptureState>? _captureSubscription;
  late final AppLifecycleListener _lifecycle;
  bool _loaded = false, _disposed = false;
  bool _mouseCaptured = false, _shopPointerTransition = false;
  Future<void>? _shopRelease;
  final _blockedKeys = <LogicalKeyboardKey>{};
  bool _showPerformance = const bool.fromEnvironment('SHOW_PERFORMANCE');
  int _ignoreLookFrames = 0;
  Offset _pendingLook = Offset.zero;
  bool _crouchPressed = false, _crouchToggle = false;
  bool _aimPressed = false, _aimToggle = false;
  int _lastMouseButtons = 0, _blockedMouseButtons = 0;
  final _weaponScroll = Stopwatch();

  void _cycleWeapon(int direction) {
    if (_game.state.phase != GamePhase.playing ||
        _game.buyOpen ||
        _game.inventory.length < 2) {
      return;
    }
    final next =
        (_game.inventory.indexOf(_game.weapon.type) + direction) %
        _game.inventory.length;
    _game.equipSlot(next);
  }

  void _clearControlModes() {
    _blockedKeys.addAll(HardwareKeyboard.instance.logicalKeysPressed);
    _blockedMouseButtons |= _lastMouseButtons;
    _lastMouseButtons = 0;
    _crouchPressed = _crouchToggle = _aimPressed = _aimToggle = false;
    _game.input.clear();
  }

  void _crouch(bool pressed) {
    final toggle = context.read<SettingsCubit>().state.toggleCrouch;
    if (toggle && pressed && !_crouchPressed) _crouchToggle = !_crouchToggle;
    _crouchPressed = pressed;
    _game.input.crouch = toggle ? _crouchToggle : pressed;
  }

  void _aim(bool pressed) {
    final toggle = context.read<SettingsCubit>().state.toggleAim;
    if (toggle && pressed && !_aimPressed) _aimToggle = !_aimToggle;
    _aimPressed = pressed;
    _game.input.aiming = toggle ? _aimToggle : pressed;
  }

  void _mouseButtons(int buttons, {bool freshDown = false}) {
    _blockedMouseButtons &= buttons;
    if (_game.state.phase != GamePhase.playing || _game.buyOpen) return;
    if (freshDown) _blockedMouseButtons = 0;
    final allowed = buttons & ~_blockedMouseButtons;
    _lastMouseButtons = allowed;
    _game.input.setFire(allowed & 1 != 0);
    _aim(allowed & 2 != 0);
  }

  bool get _touch => usesTouchControls;

  /// A screen swipe spans far fewer pixels than a mouse flick, so touch input
  /// needs a little more gain to turn the same amount. Mouse and touch still
  /// share one sensitivity setting.
  static const _touchSensitivity = 1.5;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onInactive: () => _pause('window inactive'),
      onHide: () => _pause('window hidden'),
      onPause: () => _pause('application paused'),
    );
    if (widget.launch case final launch?) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          unawaited(
            _begin(
              drill: launch.mode == GameMode.drill,
              tactical: launch.mode == GameMode.tactical,
            ),
          );
        }
      });
    }
    _game.onSound = _audio.play;
    _game.onSpatialSound = (cue, position) =>
        _audio.playSpatial(cue, position, _game.player.eye, _game.player.yaw);
    final settings = context.read<SettingsCubit>().state;
    _audio.applySettings(settings);
    unawaited(
      _audio.initialize().catchError((Object error) {
        debugPrint('Menu audio unavailable: $error');
      }),
    );
  }

  Future<void> _begin({bool drill = false, bool tactical = false}) async {
    if (_game.state.phase == GamePhase.loading) return;
    final settings = context.read<SettingsCubit>().state;
    if (!_loaded) {
      _game.loading();
      _world?.dispose();
      final world = TrainingScene(_game);
      _world = world;
      try {
        final levelAsset =
            widget.launch?.map.manifest ?? AppConfig.levelManifest;
        if (levelAsset.isNotEmpty) {
          final definition = await LevelLoader().load(levelAsset);
          if (_disposed) return;
          _game.configureLevel(definition);
        }
        await world.load(settings: settings);
        if (_disposed) return;
        _loaded = true;
        try {
          _audio.applySettings(settings);
          await _audio.initialize();
          await _audio.prepareLevelAudio(
            _game.level?.metadata.audioZones ?? [],
          );
          if (_game.level == null) await _audio.prepareCoastalAudio();
        } catch (error) {
          if (!_disposed) {
            _game.notice('Audio unavailable: ${error.runtimeType}.');
          }
        }
        if (_disposed) return;
        if (await nativePointerCaptureAvailable()) {
          if (_disposed) return;
          _pointer = PointerLock.instance;
          _captureSubscription = _pointer!.onStateChanged.listen((state) {
            _mouseCaptured = state == CaptureState.captured;
            if (state == CaptureState.released &&
                !_game.buyOpen &&
                !_shopPointerTransition) {
              _pause('native capture released');
            }
          });
        } else {
          _game.notice(
            'Mouse plugin needs a full app restart. Drag to look is available.',
          );
        }
      } catch (error) {
        if (!_disposed) _game.fail(error);
        return;
      }
    }
    if (_disposed) return;
    if (drill) _game.startDrill();
    if (tactical) _game.startTacticalRange();
    _game.start();
    _world?.setPaused(false);
    await _captureMouse();
  }

  Future<void> _captureMouse() async {
    if (_disposed) return;
    await _shopRelease;
    if (_disposed || _game.buyOpen || _game.state.phase != GamePhase.playing) {
      return;
    }
    _blockedKeys.addAll(HardwareKeyboard.instance.logicalKeysPressed);
    _focus.requestFocus();
    if (_pointer?.isSupported ?? false) {
      try {
        _pendingLook = Offset.zero;
        _ignoreLookFrames = 2;
        _pointer!.drainDelta();
        await _pointer!.capture();
        _pointer!.drainDelta();
        _mouseCaptured =
            await const MethodChannel('dev.flutter3d/flutter3d_pointer_lock')
                .invokeMethod<bool>('isCaptured') ??
            false;
      } catch (error) {
        if (!_disposed) {
          _game.notice('Mouse capture unavailable. Drag to look.');
        }
      }
    }
  }

  void _toggleBuy() {
    _clearControlModes();
    if (_game.state.phase != GamePhase.playing || !_game.session.tactical) {
      return;
    }
    _pendingLook = Offset.zero;
    _ignoreLookFrames = 2;
    if (_game.buyOpen) {
      _game.setBuyOpen(false);
      unawaited(_captureMouse());
    } else {
      _game.setBuyOpen(true);
      _mouseCaptured = false;
      _shopPointerTransition = true;
      _shopRelease = (_pointer?.release() ?? Future<void>.value()).whenComplete(
        () {
          _shopPointerTransition = false;
        },
      );
      unawaited(_shopRelease);
    }
  }

  void _openSettings() {
    _pause();
    Navigator.of(context).pushNamed('/settings');
  }

  void _pause([String reason = 'pause requested']) {
    if (_disposed) return;
    if (_game.state.phase == GamePhase.playing) {
      debugPrint('Training paused: $reason');
    }
    _game.pause();
    _clearControlModes();
    _mouseCaptured = false;
    _pendingLook = Offset.zero;
    _world?.setPaused(true);
    _audio.stop();
    unawaited(_pointer?.release());
  }

  KeyEventResult _key(FocusNode node, KeyEvent event) {
    final key = event.logicalKey;
    final down = event is KeyDownEvent;
    if (event is KeyUpEvent) _blockedKeys.remove(key);
    if (down && key == LogicalKeyboardKey.f3) {
      setState(() => _showPerformance = !_showPerformance);
      return KeyEventResult.handled;
    }
    final settings = context.read<SettingsCubit>().state;
    final bindings = GameBindings(settings.keyBindings);
    final action = bindings.actionFor(key);
    if (_game.state.phase == GamePhase.playing &&
        down &&
        (action == GameAction.buy ||
            (_game.buyOpen && key == LogicalKeyboardKey.escape))) {
      _toggleBuy();
      return KeyEventResult.handled;
    }
    if (_game.buyOpen) return KeyEventResult.handled;
    if (down && key == LogicalKeyboardKey.escape) {
      if (_game.state.phase == GamePhase.playing) {
        _pause();
      } else if (_game.state.phase == GamePhase.paused) {
        unawaited(_begin());
      }
      return KeyEventResult.handled;
    }
    if (_game.state.phase != GamePhase.playing) return KeyEventResult.ignored;
    final keys = HardwareKeyboard.instance.logicalKeysPressed.difference(
      _blockedKeys,
    );
    _game.input.forward =
        (bindings.held(GameAction.forward, keys) ? 1.0 : 0) -
        (bindings.held(GameAction.backward, keys) ? 1.0 : 0);
    _game.input.strafe =
        (bindings.held(GameAction.right, keys) ? 1.0 : 0) -
        (bindings.held(GameAction.left, keys) ? 1.0 : 0);
    _game.input.sprint = bindings.held(GameAction.sprint, keys);
    _crouch(bindings.held(GameAction.crouch, keys));
    if (down && !_blockedKeys.contains(key)) {
      switch (action) {
        case GameAction.jump:
          _game.input.jumpRequested = true;
          break;
        case GameAction.slide:
          _game.input.slideRequested = true;
          break;
        case GameAction.reload:
          _game.reload();
          break;
        case GameAction.interact:
          _world?.pickInteraction();
          _game.pickUp();
          break;
        case GameAction.drop:
          _game.drop();
          break;
        case GameAction.flash:
          _game.throwGrenade(GrenadeType.flash);
          break;
        case GameAction.smoke:
          _game.throwGrenade(GrenadeType.smoke);
          break;
        case GameAction.primary:
          _game.equipSlot(0);
          break;
        case GameAction.secondary:
          _game.equipSlot(1);
          break;
        case GameAction.fireMode:
          _game.cycleFireMode();
          break;
        default:
          break;
      }
    }
    return action == null ? KeyEventResult.ignored : KeyEventResult.handled;
  }

  void _look(Offset delta) {
    if (_game.state.phase != GamePhase.playing || _game.buyOpen) {
      return;
    }
    _pendingLook += delta;
  }

  void _tick(Duration elapsed, double dt) {
    if (_game.state.phase != GamePhase.playing) {
      return;
    }
    if (_pointer != null) {
      final capturedDelta = _pointer!.drainDelta();
      if (_ignoreLookFrames > 0) {
        _ignoreLookFrames--;
      } else {
        _look(capturedDelta);
      }
    }
    final settings = context.read<SettingsCubit>().state;
    final delta = _pendingLook;
    _pendingLook = Offset.zero;
    _game.player.look(
      delta.dx,
      delta.dy,
      settings.sensitivity * (_touch ? _touchSensitivity : 1),
      invertY: settings.invertY,
      aiming: _game.input.aiming,
      aimBlend: _world?.aimProgress ?? (_game.input.aiming ? 1.0 : 0.0),
      adsMultiplier:
          _game.weapon.type.adsSensitivity * settings.adsSensitivityScale,
    );
    _audio.applySettings(settings);
    final round = _game.session.round;
    final alive = _game.session.player.vitals.alive;
    _game.advance(dt);
    if (_game.session.round != round ||
        (alive && !_game.session.player.vitals.alive)) {
      _clearControlModes();
    }
    _audio.syncAmbient(_game.regions?.activeAudioZone);
    if (_game.level == null) {
      _audio.syncCoastalAudio(
        _game.player.position,
        _game.player.yaw,
        _game.elapsed,
        enclosure: CampusPlan.enclosure(_game.player.position),
      );
    }
    final viewport = MediaQuery.sizeOf(context);
    _world?.update(dt, settings, aspectRatio: viewport.width / viewport.height);
  }

  @override
  Widget build(
    BuildContext context,
  ) => BlocListener<SettingsCubit, GameSettings>(
    listener: (_, settings) => _audio.applySettings(settings),
    child: BlocProvider.value(
      value: _game,
      child: Focus(
        focusNode: _focus,
        onKeyEvent: _key,
        onFocusChange: (focused) {
          if (!focused && !_game.buyOpen) _pause('Flutter focus lost');
        },
        child: ColoredBox(
          color: GameColors.background,
          child: Stack(
            children: [
              BlocSelector<TrainingCubit, TrainingState, bool>(
                selector: (state) =>
                    state.phase == GamePhase.playing ||
                    state.phase == GamePhase.paused,
                builder: (context, visible) {
                  if (!visible || _world == null) {
                    return const SizedBox.expand();
                  }
                  return Listener(
                    onPointerSignal: (event) {
                      if (event is! PointerScrollEvent ||
                          event.scrollDelta.dy == 0) {
                        return;
                      }
                      if (_weaponScroll.isRunning &&
                          _weaponScroll.elapsedMilliseconds < 150) {
                        return;
                      }
                      _weaponScroll
                        ..reset()
                        ..start();
                      _cycleWeapon(event.scrollDelta.dy > 0 ? 1 : -1);
                    },
                    onPointerDown: (event) {
                      if (_game.state.phase != GamePhase.playing ||
                          _game.buyOpen ||
                          event.kind == PointerDeviceKind.touch) {
                        return;
                      }
                      _mouseButtons(event.buttons, freshDown: true);
                    },
                    onPointerUp: (event) {
                      if (!_game.buyOpen) {
                        _mouseButtons(event.buttons);
                      }
                    },
                    onPointerCancel: (_) {
                      _game.input.setFire(false);
                      _game.input.fireRequested = false;
                      _aimPressed = _aimToggle = false;
                      _game.input.aiming = false;
                      _lastMouseButtons = _blockedMouseButtons = 0;
                    },
                    onPointerMove: (event) {
                      if (event.kind != PointerDeviceKind.mouse ||
                          _game.state.phase != GamePhase.playing ||
                          _game.buyOpen) {
                        return;
                      }
                      _mouseButtons(event.buttons);
                      if (!_mouseCaptured && event.buttons != 0) {
                        _look(event.delta);
                      }
                    },
                    child: MouseRegion(
                      cursor: SystemMouseCursors.none,
                      onHover: (event) {
                        if (!_mouseCaptured) _look(event.delta);
                      },
                      child: BlocBuilder<SettingsCubit, GameSettings>(
                        builder: (context, settings) {
                          _world!.applySettings(settings);
                          return SceneView(
                            _world!.scene,
                            warmUp: true,
                            warmUpAllShadingTiers: true,
                            maxFrameRate: settings.frameRateLimit.toDouble(),
                            onTick: _tick,
                            cameraBuilder: (_) => _world!.camera(
                              context.read<SettingsCubit>().state,
                            ),
                            errorBuilder: (context, error, retry) => _error(
                              'Renderer could not start: $error',
                              retry,
                            ),
                          );
                        },
                      ),
                    ),
                  );
                },
              ),
              BlocBuilder<TrainingCubit, TrainingState>(
                builder: (context, state) => switch (state.phase) {
                  GamePhase.ready ||
                  GamePhase.paused => BlocBuilder<SettingsCubit, GameSettings>(
                    builder: (context, controls) => TrainingMenu(
                      bindings: GameBindings(controls.keyBindings),
                      state: state,
                      mapName: widget.launch?.map.name ?? _game.level?.name,
                      modeLabel:
                          widget.launch?.mode.label ??
                          (state.tactical ? 'TACTICAL RANGE' : 'TRAINING'),
                      onStart: () => unawaited(_begin()),
                      onReturn: widget.launch != null
                          ? () => Navigator.of(context).pop()
                          : null,
                      onSettings: _openSettings,
                      onTactical:
                          state.phase == GamePhase.ready ||
                              widget.launch == null
                          ? () => unawaited(_begin(tactical: true))
                          : null,
                      onDrill:
                          state.phase == GamePhase.ready ||
                              widget.launch == null
                          ? () {
                              unawaited(_begin(drill: true));
                            }
                          : null,
                      onReset: () {
                        _game.reset();
                        unawaited(_begin());
                      },
                    ),
                  ),
                  GamePhase.loading => Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'PREPARING THE RANGE',
                          style: gameText(size: 18, weight: FontWeight.w700),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Loading materials, weapons and GPU resources…',
                          style: gameText(size: 11, color: GameColors.muted),
                        ),
                      ],
                    ),
                  ),
                  GamePhase.failed => _error(
                    state.error ?? 'The range could not be loaded.',
                    () => unawaited(_begin()),
                  ),
                  GamePhase.playing => Stack(
                    children: [
                      TrainingHud(
                        state: state,
                        onPause: _pause,
                        onBuy: _game.session.tactical ? _toggleBuy : null,
                        drill: _game.drill,
                      ),
                      if (_game.level == null &&
                          !_showPerformance &&
                          !state.buyOpen)
                        Positioned(
                          top: 64,
                          left: 16,
                          child: SafeArea(
                            child: CampusOverview(
                              position: _game.player.position.clone(),
                              yaw: _game.player.yaw,
                              course: _game.campusCourse,
                              compact: _touch,
                            ),
                          ),
                        ),
                      if (_showPerformance && !_touch && _world != null)
                        Positioned(
                          top: 54,
                          left: 20,
                          child: SafeArea(
                            child: RenderPerformanceOverlay(
                              stats: _world!.scene.renderStats,
                              simulationLoop: _game.simulationLoop,
                            ),
                          ),
                        ),
                      if (_touch && !state.buyOpen)
                        TouchControls(
                          onMove: (strafe, forward) {
                            _game.input.strafe = strafe;
                            _game.input.forward = forward;
                          },
                          onLook: _look,
                          onFire: _game.input.setFire,
                          onAim: _aim,
                          onCrouch: _crouch,
                          onJump: () => _game.input.jumpRequested = true,
                          onReload: _game.reload,
                          onFlash: () => _game.throwGrenade(GrenadeType.flash),
                          onSmoke: () => _game.throwGrenade(GrenadeType.smoke),
                          onPickUp: _game.pickUp,
                          onSlide: () => _game.input.slideRequested = true,
                          onSprint: (value) => _game.input.sprint = value,
                          onDrop: _game.drop,
                          onSwitchWeapon: () => _cycleWeapon(1),
                        ),
                      if (state.buyOpen)
                        BuyMenu(game: _game, onClose: _toggleBuy),
                    ],
                  ),
                },
              ),
            ],
          ),
        ),
      ),
    ),
  );
  Widget _error(String message, VoidCallback retry) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 500),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'RANGE UNAVAILABLE',
              style: gameText(size: 21, color: GameColors.accent),
            ),
            const SizedBox(height: 16),
            Text(message, style: gameText(size: 12)),
            const SizedBox(height: 24),
            GameButton(label: 'TRY AGAIN', onPressed: retry),
            if (widget.launch != null) ...[
              const SizedBox(height: 16),
              GameButton(
                label: 'RETURN TO LOBBY',
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ],
        ),
      ),
    ),
  );

  @override
  void dispose() {
    _disposed = true;
    _lifecycle.dispose();
    unawaited(_pointer?.release());
    unawaited(_captureSubscription?.cancel());
    _focus.dispose();
    _world?.dispose();
    _audio.dispose();
    unawaited(_game.close());
    super.dispose();
  }
}
