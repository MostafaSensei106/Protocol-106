// Native UI review: P106_UI_SCREEN=home|deployment|settings|pause.
// Optional P106_UI_MOBILE=1 captures the actual layout at 390x844.
import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:protocol106_client/core/settings/settings_cubit.dart';
import 'package:protocol106_client/features/lobby/presentation/game_lobby_page.dart';
import 'package:protocol106_client/features/settings/presentation/settings_page.dart';
import 'package:protocol106_client/features/training/game/training_state.dart';
import 'package:protocol106_client/features/training/presentation/training_menu.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  if (Platform.environment['P106_UI_MOBILE'] == '1') {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
  }
  runApp(
    BlocProvider(
      create: (_) => SettingsCubit(),
      child: const Directionality(
        textDirection: TextDirection.ltr,
        child: UiPreview(),
      ),
    ),
  );
}

class UiPreview extends StatefulWidget {
  const UiPreview({super.key});
  @override
  State<UiPreview> createState() => _UiPreviewState();
}

class _UiPreviewState extends State<UiPreview> {
  final _captureKey = GlobalKey();
  late final String _screen = Platform.environment['P106_UI_SCREEN'] ?? 'home';
  Timer? _timer;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _timer = Timer(const Duration(seconds: 3), () => unawaited(_capture()));
    });
  }

  Future<void> _capture() async {
    try {
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted) return;
      final boundary =
          _captureKey.currentContext!.findRenderObject()!
              as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 1);
      try {
        final data = await image.toByteData(format: ui.ImageByteFormat.png);
        final directory = Directory('/tmp/protocol106-ui');
        await directory.create(recursive: true);
        final target =
            '${directory.path}/$_screen-${Platform.environment['P106_UI_MOBILE'] == '1' ? 'mobile' : 'desktop'}.png';
        await File(target).writeAsBytes(data!.buffer.asUint8List());
        stdout.writeln('UI_CAPTURED $target');
      } finally {
        image.dispose();
      }
      await SystemNavigator.pop();
    } catch (error, stack) {
      stderr.writeln('UI_CAPTURE_FAILED $error\n$stack');
      exit(1);
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    void noop() {}
    final page = switch (_screen) {
      'home' => const GameLobbyPage(),
      'deployment' => const GameLobbyPage(initialSetup: true),
      'settings' => const SettingsPage(),
      'pause' => TrainingMenu(
        state: const TrainingState(
          phase: GamePhase.paused,
          score: 1250,
          destroyed: 8,
          shots: 20,
          hits: 15,
          elapsed: 75,
        ),
        mapName: 'Range 106',
        modeLabel: 'Training',
        onStart: noop,
        onReset: noop,
        onSettings: noop,
        onReturn: noop,
      ),
      _ => throw ArgumentError('Unknown UI screen $_screen'),
    };
    final mobile = Platform.environment['P106_UI_MOBILE'] == '1';
    final size = mobile ? const Size(390, 844) : const Size(1280, 720);
    return Center(
      child: FittedBox(
        child: SizedBox(
          width: size.width,
          height: size.height,
          child: RepaintBoundary(
            key: _captureKey,
            child: MediaQuery(
              data: MediaQueryData(size: size, devicePixelRatio: 1),
              child: page,
            ),
          ),
        ),
      ),
    );
  }
}
