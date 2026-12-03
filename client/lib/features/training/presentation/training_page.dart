import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter3d_pointer_lock/flutter3d_pointer_lock.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_scene/scene.dart';

import '../../../core/audio/game_audio.dart';
import '../../../core/settings/settings_cubit.dart';
import '../../../widgets/game_button.dart';
import '../game/training_cubit.dart';
import '../game/training_scene.dart';
import '../game/training_state.dart';
import '../game/weapon_state.dart';
import 'touch_controls.dart';
import 'training_hud.dart';
import 'training_menu.dart';

class TrainingPage extends StatefulWidget {
  const TrainingPage({super.key});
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
  bool get _touch =>
      defaultTargetPlatform == TargetPlatform.android ||
      defaultTargetPlatform == TargetPlatform.iOS;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onInactive: _pause,
      onHide: _pause,
      onPause: _pause,
    );
    _game.onSound = _audio.play;
  }

  Future<void> _begin() async {
    if (_game.state.phase == GamePhase.loading) return;
    if (!_loaded) {
      _game.loading();
      _world?.dispose();
      final world = TrainingScene(_game);
      _world = world;
      try {
        await world.load();
        if (_disposed) return;
        _loaded = true;
        unawaited(
          _audio.initialize().catchError((Object error) {
            if (!_disposed) _game.notice('Sound unavailable on this device.');
          }),
        );
        _pointer = PointerLock.instance;
        _captureSubscription = _pointer!.onStateChanged.listen((state) {
          if (state == CaptureState.released) _pause();
        });
      } catch (error) {
        if (!_disposed) _game.fail(error);
        return;
      }
    }
    if (_disposed) return;
    _game.start();
    _focus.requestFocus();
    if (_pointer?.isSupported ?? false) {
      try {
        await _pointer!.capture();
      } catch (error) {
        if (!_disposed)
          _game.notice('Mouse capture unavailable. Drag to look.');
      }
    }
  }

  void _pause() {
    if (_disposed) return;
    _game.pause();
    unawaited(_pointer?.release());
  }

  KeyEventResult _key(FocusNode node, KeyEvent event) {
    final key = event.logicalKey;
    if (event is KeyDownEvent && key == LogicalKeyboardKey.escape) {
      if (_game.state.phase == GamePhase.playing) {
        _pause();
      } else if (_game.state.phase == GamePhase.paused) {
        unawaited(_begin());
      }
      return KeyEventResult.handled;
    }
    if (_game.state.phase != GamePhase.playing) return KeyEventResult.ignored;
    final pressed = HardwareKeyboard.instance.logicalKeysPressed;
    _game.input.forward =
        (pressed.contains(LogicalKeyboardKey.keyW) ? 1.0 : 0) -
        (pressed.contains(LogicalKeyboardKey.keyS) ? 1.0 : 0);
    _game.input.strafe =
        (pressed.contains(LogicalKeyboardKey.keyD) ? 1.0 : 0) -
        (pressed.contains(LogicalKeyboardKey.keyA) ? 1.0 : 0);
    _game.input.sprint =
        pressed.contains(LogicalKeyboardKey.shiftLeft) ||
        pressed.contains(LogicalKeyboardKey.shiftRight);
    if (event is KeyDownEvent) {
      if (key == LogicalKeyboardKey.space) _game.input.jumpRequested = true;
      if (key == LogicalKeyboardKey.keyR) _game.reload();
      if (key == LogicalKeyboardKey.digit1) _game.equip(WeaponType.rifle);
      if (key == LogicalKeyboardKey.digit2) _game.equip(WeaponType.pistol);
    }
    return [
          LogicalKeyboardKey.keyW,
          LogicalKeyboardKey.keyA,
          LogicalKeyboardKey.keyS,
          LogicalKeyboardKey.keyD,
          LogicalKeyboardKey.space,
          LogicalKeyboardKey.shiftLeft,
          LogicalKeyboardKey.shiftRight,
          LogicalKeyboardKey.keyR,
          LogicalKeyboardKey.digit1,
          LogicalKeyboardKey.digit2,
        ].contains(key)
        ? KeyEventResult.handled
        : KeyEventResult.ignored;
  }

  void _look(Offset delta) {
    if (_game.state.phase != GamePhase.playing) return;
    final settings = context.read<SettingsCubit>().state;
    _game.player.look(
      delta.dx,
      delta.dy,
      settings.sensitivity *
          (_game.input.aiming ? 0.55 : 1) *
          (_touch ? 1.7 : 1),
      invertY: settings.invertY,
    );
  }

  void _tick(Duration elapsed, double dt) {
    if (_game.state.phase != GamePhase.playing) return;
    if (_pointer?.isCaptured ?? false) _look(_pointer!.drainDelta());
    final settings = context.read<SettingsCubit>().state;
    _audio.volume = settings.volume;
    _game.advance(dt);
    _world?.update(dt, settings);
  }

  @override
  Widget build(BuildContext context) => BlocProvider.value(
    value: _game,
    child: Focus(
      focusNode: _focus,
      onKeyEvent: _key,
      onFocusChange: (focused) {
        if (!focused) _pause();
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
                if (!visible || _world == null) return const SizedBox.expand();
                return Listener(
                  onPointerDown: (event) {
                    if (_game.state.phase != GamePhase.playing ||
                        event.kind == PointerDeviceKind.touch)
                      return;
                    _game.input.firing =
                        event.buttons & kPrimaryMouseButton != 0;
                    _game.input.aiming =
                        event.buttons & kSecondaryMouseButton != 0;
                  },
                  onPointerUp: (event) {
                    _game.input.firing =
                        event.buttons & kPrimaryMouseButton != 0;
                    _game.input.aiming =
                        event.buttons & kSecondaryMouseButton != 0;
                  },
                  onPointerCancel: (_) {
                    _game.input.firing = false;
                    _game.input.aiming = false;
                  },
                  onPointerMove: (event) {
                    if (!(_pointer?.isCaptured ?? false) && event.buttons != 0)
                      _look(event.delta);
                  },
                  child: MouseRegion(
                    cursor: SystemMouseCursors.none,
                    child: SceneView(
                      _world!.scene,
                      onTick: _tick,
                      cameraBuilder: (_) =>
                          _world!.camera(context.read<SettingsCubit>().state),
                      errorBuilder: (context, error, retry) =>
                          _error('Renderer could not start: $error', retry),
                    ),
                  ),
                );
              },
            ),
            BlocBuilder<TrainingCubit, TrainingState>(
              builder: (context, state) => switch (state.phase) {
                GamePhase.ready || GamePhase.paused => TrainingMenu(
                  state: state,
                  onStart: () => unawaited(_begin()),
                  onReset: () {
                    _game.reset();
                    unawaited(_begin());
                  },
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
                    TrainingHud(state: state, onPause: _pause),
                    if (_touch)
                      TouchControls(
                        onMove: (strafe, forward) {
                          _game.input.strafe = strafe;
                          _game.input.forward = forward;
                        },
                        onLook: _look,
                        onFire: (value) => _game.input.firing = value,
                        onJump: () => _game.input.jumpRequested = true,
                        onReload: _game.reload,
                      ),
                  ],
                ),
              },
            ),
          ],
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
