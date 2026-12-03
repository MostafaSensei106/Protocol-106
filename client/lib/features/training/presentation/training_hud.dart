import 'package:flutter/widgets.dart';

import '../../../widgets/game_button.dart';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/settings/settings_cubit.dart';
import '../game/training_state.dart';
import '../game/weapon_state.dart';

class TrainingHud extends StatelessWidget {
  const TrainingHud({super.key, required this.state, required this.onPause});
  final TrainingState state;
  final VoidCallback onPause;

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsCubit>().state;
    final showHit = state.hitMarker > 0 && settings.hitMarkers;
    return Stack(
      children: [
        const IgnorePointer(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0x7710191e),
                  Color(0x0010191e),
                  Color(0x0010191e),
                  Color(0x9910191e),
                ],
                stops: [0, 0.22, 0.7, 1],
              ),
            ),
            child: SizedBox.expand(),
          ),
        ),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'P106  /  FIELD LAB',
                            style: gameText(
                              size: 14,
                              weight: FontWeight.w800,
                              spacing: 2,
                            ),
                          ),
                          const SizedBox(height: 7),
                          Text(
                            'LOCAL TRAINING   •   RANGE 01',
                            style: gameText(size: 10, color: GameColors.teal),
                          ),
                        ],
                      ),
                    ),
                    _stat('SCORE', state.score.toString().padLeft(4, '0')),
                    const SizedBox(width: 26),
                    _stat('TARGETS', '${state.destroyed}'),
                    const SizedBox(width: 26),
                    GameButton(
                      label: 'ESC  PAUSE',
                      compact: true,
                      onPressed: onPause,
                    ),
                  ],
                ),
                const Spacer(),
                if (state.notice.isNotEmpty)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      state.notice,
                      style: gameText(size: 10, color: GameColors.accent),
                    ),
                  ),
                const SizedBox(height: 12),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '100',
                            style: gameText(size: 34, weight: FontWeight.w700),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'HEALTH  /  TRAINING',
                            style: gameText(size: 9, color: GameColors.muted),
                          ),
                          const SizedBox(height: 18),
                          Text(
                            state.sliding ? 'SLIDING' : 'WASD MOVE   SHIFT SPRINT   C SLIDE   SPACE JUMP',
                            style: gameText(size: 10, color: GameColors.muted),
                          ),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          state.weapon.label,
                          style: gameText(
                            size: 12,
                            weight: FontWeight.w700,
                            spacing: 2,
                          ),
                        ),
                        const SizedBox(height: 5),
                        RichText(
                          text: TextSpan(
                            children: [
                              TextSpan(
                                text: state.ammo.toString().padLeft(2, '0'),
                                style: gameText(
                                  size: 42,
                                  color: state.ammo < 6
                                      ? GameColors.accent
                                      : GameColors.ink,
                                  weight: FontWeight.w800,
                                ),
                              ),
                              TextSpan(
                                text: ' / ∞',
                                style: gameText(
                                  size: 22,
                                  color: GameColors.muted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          state.reloading
                              ? 'RELOADING  ${(state.reloadProgress * 100).round()}%'
                              : '${state.slots.indexed.map((slot) => "${slot.$1 + 1} ${slot.$2}").join("   ")}   R RELOAD   G DROP',
                          style: gameText(
                            size: 10,
                            color: state.reloading
                                ? GameColors.accent
                                : GameColors.muted,
                          ),
                        ),
                        if (state.reloading) ...[
                          const SizedBox(height: 8),
                          SizedBox(
                            width: 160,
                            height: 3,
                            child: Stack(
                              children: [
                                Container(color: GameColors.line),
                                FractionallySizedBox(
                                  widthFactor: state.reloadProgress,
                                  child: Container(color: GameColors.accent),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        IgnorePointer(
          child: Center(
            child: SizedBox(
              width: 42 * settings.crosshairScale * (state.aiming ? 0.65 : 1),
              height: 42 * settings.crosshairScale * (state.aiming ? 0.65 : 1),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Container(
                    width: 3,
                    height: 3,
                    decoration: BoxDecoration(
                      color: showHit ? GameColors.accent : GameColors.ink,
                      shape: BoxShape.circle,
                    ),
                  ),
                  for (final alignment in [
                    Alignment.topCenter,
                    Alignment.bottomCenter,
                  ])
                    Align(
                      alignment: alignment,
                      child: Container(
                        width: 2,
                        height: 10,
                        color: showHit ? GameColors.accent : GameColors.ink,
                      ),
                    ),
                  for (final alignment in [
                    Alignment.centerLeft,
                    Alignment.centerRight,
                  ])
                    Align(
                      alignment: alignment,
                      child: Container(
                        width: 10,
                        height: 2,
                        color: showHit ? GameColors.accent : GameColors.ink,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        if (state.pickupPrompt.isNotEmpty)
          IgnorePointer(
            child: Align(
              alignment: const Alignment(0, 0.38),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: GameColors.panel,
                  border: Border.all(color: GameColors.teal),
                ),
                child: Text(
                  state.pickupPrompt,
                  style: gameText(size: 12, color: GameColors.teal),
                ),
              ),
            ),
          ),
        if (showHit)
          IgnorePointer(
            child: Align(
              alignment: const Alignment(0, -0.13),
              child: Text(
                'HIT',
                style: gameText(
                  size: 11,
                  color: GameColors.accent,
                  weight: FontWeight.w800,
                  spacing: 3,
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _stat(String label, String value) => Column(
    crossAxisAlignment: CrossAxisAlignment.end,
    children: [
      Text(label, style: gameText(size: 9, color: GameColors.muted)),
      const SizedBox(height: 5),
      Text(value, style: gameText(size: 21, weight: FontWeight.w700)),
    ],
  );
}
