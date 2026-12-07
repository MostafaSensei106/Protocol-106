import 'package:flutter/widgets.dart';

import '../../../widgets/game_button.dart';
import '../game/training_state.dart';
import 'range_backdrop.dart';

class TrainingMenu extends StatelessWidget {
  const TrainingMenu({
    super.key,
    required this.state,
    required this.onStart,
    required this.onReset,
    required this.onSettings,
    this.onDrill,
  });
  final TrainingState state;
  final VoidCallback onStart, onReset, onSettings;
  final VoidCallback? onDrill;

  @override
  Widget build(BuildContext context) => RangeBackdrop(
    child: SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(32),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 820),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    'Protpcol 106',
                    style: gameText(
                      size: 82,
                      weight: FontWeight.w900,
                      spacing: -3,
                    ),
                  ),
                ),
                const SizedBox(height: 64),
                GameButton(
                  label: state.phase == GamePhase.paused ? 'RESUME' : 'PLAY',
                  primary: true,
                  onPressed: onStart,
                ),
                if (onDrill != null) ...[
                  const SizedBox(height: 16),
                  GameButton(label: '60 SECOND DRILL', onPressed: onDrill!),
                ],
                if (state.phase == GamePhase.paused) ...[
                  const SizedBox(height: 16),
                  GameButton(label: 'RESTART', onPressed: onReset),
                  const SizedBox(height: 16),
                  GameButton(label: 'SETTINGS', onPressed: onSettings),
                ],
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
