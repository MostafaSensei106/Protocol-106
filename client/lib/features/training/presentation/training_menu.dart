import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/settings/game_settings.dart';
import '../../../core/settings/settings_cubit.dart';
import '../../../widgets/game_button.dart';
import '../game/training_state.dart';
import 'range_backdrop.dart';

class TrainingMenu extends StatelessWidget {
  const TrainingMenu({
    super.key,
    required this.state,
    required this.onStart,
    required this.onReset,
    required this.onTestSound,
    required this.onSettings,
  });
  final TrainingState state;
  final VoidCallback onStart, onReset, onTestSound, onSettings;
  @override
  Widget build(BuildContext context) => ColoredBox(
    color: state.phase == GamePhase.paused
        ? const Color(0xcb10181e)
        : GameColors.background,
    child: RangeBackdrop(
      child: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: Padding(
                padding: EdgeInsets.all(constraints.maxWidth < 700 ? 24 : 48),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1060),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 10,
                              height: 10,
                              color: GameColors.accent,
                            ),
                            const SizedBox(width: 12),
                            Text(
                              'PROTOCOL 106',
                              style: gameText(
                                size: 12,
                                weight: FontWeight.w800,
                                spacing: 3,
                              ),
                            ),
                            const Spacer(),
                            Text(
                              constraints.maxWidth < 600
                                  ? 'LOCAL'
                                  : 'OFFLINE  /  BUILD 001',
                              style: gameText(size: 10, color: GameColors.teal),
                            ),
                          ],
                        ),
                        const SizedBox(height: 48),
                        Flex(
                          direction: constraints.maxWidth < 1000
                              ? Axis.vertical
                              : Axis.horizontal,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SizedBox(
                              width: constraints.maxWidth < 1000 ? null : 560,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    state.phase == GamePhase.paused
                                        ? 'SESSION PAUSED'
                                        : 'TACTICAL TRAINING  /  SECTOR 106',
                                    style: gameText(
                                      size: 11,
                                      color: GameColors.teal,
                                      spacing: 2,
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                  Text(
                                    'FIELD\nOPS.',
                                    style: gameText(
                                      size: constraints.maxWidth < 600
                                          ? 68
                                          : 104,
                                      weight: FontWeight.w900,
                                      spacing: -5,
                                    ).copyWith(height: 0.90),
                                  ),
                                  const SizedBox(height: 25),
                                  ConstrainedBox(
                                    constraints: const BoxConstraints(
                                      maxWidth: 390,
                                    ),
                                    child: Text(
                                      'An open-sky range. Six weapons. Five targets.\nMove with purpose. Make every shot count.',
                                      style: gameText(
                                        size: 13,
                                        color: GameColors.muted,
                                      ).copyWith(height: 1.8),
                                    ),
                                  ),
                                  const SizedBox(height: 30),
                                  Wrap(
                                    spacing: 12,
                                    runSpacing: 12,
                                    children: [
                                      GameButton(
                                        label: state.phase == GamePhase.paused
                                            ? 'RESUME TRAINING  →'
                                            : 'ENTER THE RANGE  →',
                                        primary: true,
                                        onPressed: onStart,
                                      ),
                                      if (state.phase == GamePhase.paused)
                                        GameButton(
                                          label: 'RESET SESSION',
                                          onPressed: onReset,
                                        ),
                                    ],
                                  ),
                                  const SizedBox(height: 20),
                                  Text(
                                    'LOCAL PLAY  •  NO SERVER REQUIRED',
                                    style: gameText(
                                      size: 9,
                                      color: GameColors.muted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (constraints.maxWidth < 1000)
                              const SizedBox(height: 40),
                            ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 340),
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  color: GameColors.panel,
                                  border: Border.all(color: GameColors.line),
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.all(24),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'RANGE SETUP',
                                        style: gameText(
                                          size: 11,
                                          color: GameColors.teal,
                                          spacing: 2,
                                        ),
                                      ),
                                      const SizedBox(height: 24),
                                      BlocBuilder<SettingsCubit, GameSettings>(
                                        builder: (context, settings) {
                                          final cubit = context
                                              .read<SettingsCubit>();
                                          return Column(
                                            children: [
                                              SettingBar(
                                                label: 'MOUSE SENSITIVITY',
                                                display:
                                                    (settings.sensitivity *
                                                            1000)
                                                        .toStringAsFixed(1),
                                                value: settings.sensitivity,
                                                min: 0.0005,
                                                max: 0.006,
                                                onChanged: (v) => cubit.update(
                                                  settings.copyWith(
                                                    sensitivity: v,
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(height: 18),
                                              SettingBar(
                                                label: 'FIELD OF VIEW',
                                                display:
                                                    '${settings.fieldOfView.round()}°',
                                                value: settings.fieldOfView,
                                                min: 60,
                                                max: 100,
                                                onChanged: (v) => cubit.update(
                                                  settings.copyWith(
                                                    fieldOfView: v,
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(height: 18),
                                              SettingBar(
                                                label: 'SOUND',
                                                display:
                                                    '${(settings.volume * 100).round()}%',
                                                value: settings.volume,
                                                min: 0,
                                                max: 1,
                                                onChanged: (v) => cubit.update(
                                                  settings.copyWith(volume: v),
                                                ),
                                              ),
                                            ],
                                          );
                                        },
                                      ),
                                      const SizedBox(height: 22),
                                      Container(
                                        height: 1,
                                        color: GameColors.line,
                                      ),
                                      const SizedBox(height: 18),
                                      Text(
                                        'WASD    Move\nMOUSE   Look / Left fire / Right aim\nSHIFT   Sprint\nC       Slide while running\nCTRL    Hold to crouch\nSPACE   Jump\nR       Reload\n1 / 2   Switch slots\nF / G   Pick up / Drop\nESC     Release mouse / Pause',
                                        style: gameText(
                                          size: 11,
                                          color: GameColors.muted,
                                        ).copyWith(height: 1.9),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 24),
                        Wrap(
                          spacing: 16,
                          runSpacing: 10,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            GameButton(
                              label: 'SOUND TEST',
                              compact: true,
                              onPressed: onTestSound,
                            ),
                            GameButton(
                              label: 'ALL SETTINGS  →',
                              compact: true,
                              onPressed: onSettings,
                            ),
                            if (state.notice.isNotEmpty)
                              Text(
                                state.notice,
                                style: gameText(
                                  size: 10,
                                  color: GameColors.teal,
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 42),
                        Container(height: 1, color: GameColors.line),
                        const SizedBox(height: 16),
                        Text(
                          'SECTOR 01  /  OPEN-AIR RANGE     •     DAYLIGHT OPERATIONS',
                          style: gameText(size: 9, color: GameColors.muted),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
