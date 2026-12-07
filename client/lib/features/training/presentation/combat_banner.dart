import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../../widgets/game_button.dart';
import '../game/training_state.dart';

class CombatBanner extends StatelessWidget {
  const CombatBanner({super.key, required this.state});
  final TrainingState state;
  @override
  Widget build(BuildContext context) => Positioned(
    top: MediaQuery.sizeOf(context).height * .17,
    left: 20,
    right: 20,
    child: IgnorePointer(
      child: Center(
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 180),
          child: state.bannerTime <= 0
              ? const SizedBox.shrink()
              : ConstrainedBox(
                  key: ValueKey(state.bannerTitle),
                  constraints: BoxConstraints(
                    maxWidth: state.roundBanner ? 650 : 430,
                  ),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 20,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xe610191e),
                      border: Border(
                        top: BorderSide(color: _color, width: 3),
                        bottom: BorderSide(
                          color: _color.withValues(alpha: .35),
                        ),
                      ),
                      gradient: const LinearGradient(
                        colors: [
                          Color(0xdd11191e),
                          Color(0xf5243035),
                          Color(0xdd11191e),
                        ],
                      ),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Transform.rotate(
                          angle: math.pi / 4,
                          child: Container(
                            width: 24,
                            height: 24,
                            decoration: BoxDecoration(
                              border: Border.all(color: _color, width: 2),
                            ),
                            child: Transform.rotate(
                              angle: -math.pi / 4,
                              child: Center(
                                child: Text(
                                  state.roundBanner ? 'V' : '+',
                                  style: gameText(
                                    size: 16,
                                    color: _color,
                                    weight: FontWeight.w900,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 18),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            state.bannerTitle,
                            style: gameText(
                              size: state.roundBanner ? 30 : 24,
                              color: _color,
                              weight: FontWeight.w900,
                              spacing: 2,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          state.bannerSubtitle,
                          textAlign: TextAlign.center,
                          style: gameText(size: 11, color: GameColors.ink),
                        ),
                      ],
                    ),
                  ),
                ),
        ),
      ),
    ),
  );
  Color get _color => state.bannerTitle.startsWith('COUNTER')
      ? GameColors.teal
      : GameColors.accent;
}
