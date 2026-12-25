import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/services/shared_prefs/shared_prefs_service.dart';
import 'core/settings/settings_cubit.dart';
import 'core/utils/bloc/bloc_observer.dart';
import 'features/training/presentation/training_page.dart';
import 'features/lobby/presentation/game_lobby_page.dart';
import 'game/session/game_launch.dart';
import 'features/settings/presentation/settings_page.dart';
import 'widgets/game_button.dart';
import 'core/theme/game_tokens.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  Bloc.observer = const AppBlocObserver(enableLogging: false);
  SettingsCubit settings;
  try {
    settings = SettingsCubit(
      storage: SharedPrefsService(await SharedPreferences.getInstance()),
    );
    await settings.load();
  } catch (error) {
    debugPrint('Local preferences unavailable: $error');
    settings = SettingsCubit();
  }
  runApp(Protocol106App(settings: settings));
}

class Protocol106App extends StatelessWidget {
  const Protocol106App({super.key, this.settings});
  final SettingsCubit? settings;
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => settings ?? SettingsCubit(),
    child: Directionality(
      textDirection: TextDirection.ltr,
      child: DefaultTextStyle(
        style: const TextStyle(
          color: GameColors.ink,
          fontFamily: GameTokens.interfaceFont,
          fontFamilyFallback: GameTokens.fontFallback,
        ),
        child: MediaQuery.fromView(
          view: View.of(context),
          child: Navigator(
            onGenerateRoute: (settings) => PageRouteBuilder(
              pageBuilder: (context, animation, secondaryAnimation) =>
                  switch (settings.name) {
                    '/settings' => const SettingsPage(),
                    '/mission' when settings.arguments is GameLaunch =>
                      TrainingPage(launch: settings.arguments as GameLaunch),
                    _ => const GameLobbyPage(),
                  },
            ),
          ),
        ),
      ),
    ),
  );
}
