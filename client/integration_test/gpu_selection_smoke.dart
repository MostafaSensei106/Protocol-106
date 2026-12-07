// Run as a Linux application with an isolated XDG_CONFIG_HOME. This exercises
// the real native preference channel and a restart into the requested adapter.
import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:protocol106_client/core/rendering/gpu_selection.dart';
import 'package:protocol106_client/core/settings/settings_cubit.dart';
import 'package:protocol106_client/features/settings/presentation/settings_page.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  const requested = String.fromEnvironment('GPU_SMOKE_ADAPTER');
  if (requested.isEmpty) throw StateError('GPU_SMOKE_ADAPTER is required');
  const service = GpuSelectionService();
  final configuration = await service.configuration();
  final adapters = await discoverLinuxAdapters();
  if (!adapters.any((gpu) => gpu.id == requested)) {
    throw StateError('Requested adapter is not installed');
  }
  debugPrint('GPU_SMOKE_CONFIG $configuration');
  for (final gpu in adapters) {
    debugPrint('GPU_SMOKE_ADAPTER ${gpu.id} ${gpu.name} ${gpu.driver}');
  }
  runApp(
    BlocProvider(
      create: (_) => SettingsCubit(),
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: MediaQuery.fromView(
          view: WidgetsBinding.instance.platformDispatcher.views.first,
          child: const SettingsPage(),
        ),
      ),
    ),
  );
  if (configuration['startup'] != requested) {
    await service.select(requested);
    final saved = await service.configuration();
    if (saved['saved'] != requested) {
      throw StateError('GPU preference did not persist');
    }
    await service.restart();
    return;
  }
  if (configuration['saved'] != requested) {
    throw StateError('Restart lost GPU preference');
  }
  debugPrint('GPU_SMOKE_RESTART_PASSED $requested');
  // Keep the native process alive briefly for external driver/PID verification.
  await Future<void>.delayed(const Duration(seconds: 30));
  await service.select('auto');
  final reset = await service.configuration();
  if (reset['saved'] != 'auto') throw StateError('System-default reset failed');
  debugPrint('GPU_SMOKE_RESET_PASSED');
  await SystemNavigator.pop();
}
