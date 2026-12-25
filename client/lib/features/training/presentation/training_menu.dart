import 'package:flutter/widgets.dart';

import '../../../widgets/game_button.dart';
import '../../../core/input/game_actions.dart';
import '../../../widgets/game_layout.dart';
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
    this.onTactical,
    this.onReturn,
    this.mapName,
    this.modeLabel,
    this.bindings,
  });

  final TrainingState state;
  final VoidCallback onStart, onReset, onSettings;
  final VoidCallback? onDrill, onTactical, onReturn;
  final String? mapName, modeLabel;
  final GameBindings? bindings;

  @override
  Widget build(BuildContext context) {
    if (state.phase == GamePhase.paused) {
      return _PauseOverlay(
        state: state,
        onResume: onStart,
        onReset: onReset,
        onSettings: onSettings,
        onDrill: onDrill,
        onTactical: onTactical,
        onReturn: onReturn,
        mapName: mapName,
        modeLabel: modeLabel,
        bindings: bindings,
      );
    }
    return RangeBackdrop(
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
                      'PROTOCOL 106',
                      style: gameText(
                        size: 82,
                        weight: FontWeight.w900,
                        spacing: -3,
                      ),
                    ),
                  ),
                  const SizedBox(height: 64),
                  GameButton(label: 'PLAY', primary: true, onPressed: onStart),
                  if (onTactical != null) ...[
                    const SizedBox(height: 16),
                    GameButton(label: 'TACTICAL RANGE', onPressed: onTactical!),
                  ],
                  if (onDrill != null) ...[
                    const SizedBox(height: 16),
                    GameButton(label: '60 SECOND DRILL', onPressed: onDrill!),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PauseOverlay extends StatelessWidget {
  const _PauseOverlay({
    required this.state,
    required this.onResume,
    required this.onReset,
    required this.onSettings,
    this.onDrill,
    this.onTactical,
    this.onReturn,
    this.mapName,
    this.modeLabel,
    this.bindings,
  });

  final TrainingState state;
  final VoidCallback onResume, onReset, onSettings;
  final VoidCallback? onDrill, onTactical, onReturn;
  final String? mapName, modeLabel;
  final GameBindings? bindings;

  @override
  Widget build(BuildContext context) {
    final accuracy = state.shots > 0
        ? ((state.hits / state.shots) * 100).round()
        : 0;
    final minutes = (state.elapsed ~/ 60).toString().padLeft(2, '0');
    final seconds = (state.elapsed.floor() % 60).toString().padLeft(2, '0');
    final location = (mapName?.trim().isNotEmpty ?? false)
        ? mapName!.toUpperCase()
        : 'RANGE 106';
    final mode = (modeLabel?.trim().isNotEmpty ?? false)
        ? modeLabel!.toUpperCase()
        : (state.tactical ? 'TACTICAL RANGE' : 'TRAINING');

    return SizedBox.expand(
      child: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xd90a1014), Color(0xeb0e171d), Color(0xd9080d11)],
          ),
        ),
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final compact = constraints.maxWidth < 760;
              final short = usesTouchControls && constraints.maxHeight < 500;
              return SingleChildScrollView(
                padding: EdgeInsets.all(compact ? 18 : 32),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 940),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _header(location, mode, compact),
                        SizedBox(height: short ? 12 : 22),
                        if (compact && !short) ...[
                          _actionsColumn(),
                          const SizedBox(height: 18),
                          _telemetryCard(accuracy, '$minutes:$seconds'),
                          const SizedBox(height: 18),
                          _controlsCard(bindings ?? GameBindings()),
                        ] else
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(flex: 5, child: _actionsColumn()),
                              const SizedBox(width: 22),
                              Expanded(
                                flex: 6,
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    _telemetryCard(
                                      accuracy,
                                      '$minutes:$seconds',
                                    ),
                                    const SizedBox(height: 16),
                                    _controlsCard(bindings ?? GameBindings()),
                                  ],
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _header(String location, String mode, bool compact) => Container(
    padding: EdgeInsets.symmetric(
      horizontal: compact ? 14 : 20,
      vertical: compact ? 14 : 16,
    ),
    decoration: BoxDecoration(
      color: const Color(0xe0121c22),
      border: Border.all(color: GameColors.line),
      borderRadius: BorderRadius.circular(4),
    ),
    child: Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 14,
      runSpacing: 10,
      children: [
        Wrap(
          spacing: 14,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: GameColors.accent,
                borderRadius: BorderRadius.circular(2),
              ),
              child: Text(
                'PAUSED',
                style: gameText(
                  size: 11,
                  color: GameColors.background,
                  weight: FontWeight.w900,
                  spacing: 1.5,
                ),
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'PROTOCOL 106',
                  style: gameText(
                    size: compact ? 18 : 22,
                    weight: FontWeight.w900,
                    spacing: 1.5,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '$location  //  $mode',
                  style: gameText(
                    size: 10,
                    color: GameColors.teal,
                    spacing: 1.2,
                  ),
                ),
              ],
            ),
          ],
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            border: Border.all(color: GameColors.line),
            borderRadius: BorderRadius.circular(3),
          ),
          child: Text(
            usesTouchControls ? 'TAP RESUME TO CONTINUE' : 'ESC  RESUME',
            style: gameText(size: 10, color: GameColors.muted),
          ),
        ),
      ],
    ),
  );

  Widget _actionsColumn() => Container(
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      color: const Color(0xe0121c22),
      border: Border.all(color: GameColors.line),
      borderRadius: BorderRadius.circular(4),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'COMMAND',
          style: gameText(size: 10, color: GameColors.teal, spacing: 2),
        ),
        const SizedBox(height: 14),
        GameButton(label: 'RESUME MISSION', primary: true, onPressed: onResume),
        const SizedBox(height: 10),
        GameButton(label: 'RESTART', onPressed: onReset),
        const SizedBox(height: 10),
        GameButton(label: 'SETTINGS', onPressed: onSettings),
        if (onTactical != null || onDrill != null) ...[
          const SizedBox(height: 18),
          Container(height: 1, color: GameColors.line),
          const SizedBox(height: 14),
          Text(
            'SWITCH MODE',
            style: gameText(size: 10, color: GameColors.muted, spacing: 1.6),
          ),
          if (onTactical != null) ...[
            const SizedBox(height: 10),
            GameButton(
              label: 'TACTICAL RANGE',
              compact: true,
              onPressed: onTactical!,
            ),
          ],
          if (onDrill != null) ...[
            const SizedBox(height: 8),
            GameButton(
              label: '60 SECOND DRILL',
              compact: true,
              onPressed: onDrill!,
            ),
          ],
        ],
        if (onReturn != null) ...[
          const SizedBox(height: 18),
          Container(height: 1, color: GameColors.line),
          const SizedBox(height: 14),
          GameButton(label: 'RETURN TO LOBBY', onPressed: onReturn!),
        ],
      ],
    ),
  );

  Widget _telemetryCard(int accuracy, String clock) => Container(
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      color: const Color(0xe0121c22),
      border: Border.all(color: GameColors.line),
      borderRadius: BorderRadius.circular(4),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'SESSION TELEMETRY',
          style: gameText(size: 10, color: GameColors.teal, spacing: 2),
        ),
        const SizedBox(height: 14),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            _statTile('SCORE', '${state.score}', GameColors.accent),
            _statTile('ELIMINATIONS', '${state.destroyed}', GameColors.ink),
            _statTile('ACCURACY', '$accuracy%', GameColors.teal),
            _statTile('ELAPSED', clock, GameColors.ink),
          ],
        ),
        if (state.tactical) ...[
          const SizedBox(height: 14),
          Container(height: 1, color: GameColors.line),
          const SizedBox(height: 12),
          Text(
            'HP ${state.health}  ·  ARMOR ${state.armor}  ·  \$${state.money}',
            style: gameText(size: 11, color: GameColors.ink),
          ),
          if (state.roundLabel.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              state.roundLabel,
              style: gameText(size: 10, color: GameColors.muted),
            ),
          ],
        ],
      ],
    ),
  );

  Widget _statTile(String label, String value, Color accent) => Container(
    width: 116,
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
    decoration: BoxDecoration(
      color: const Color(0xff0d151a),
      border: Border.all(color: GameColors.line),
      borderRadius: BorderRadius.circular(3),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: gameText(size: 9, color: GameColors.muted)),
        const SizedBox(height: 4),
        Text(
          value,
          style: gameText(size: 18, color: accent, weight: FontWeight.w800),
        ),
      ],
    ),
  );

  Widget _controlsCard(GameBindings keys) => Container(
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      color: const Color(0xe0121c22),
      border: Border.all(color: GameColors.line),
      borderRadius: BorderRadius.circular(4),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'FIELD CONTROLS',
          style: gameText(size: 10, color: GameColors.teal, spacing: 2),
        ),
        const SizedBox(height: 14),
        Wrap(
          spacing: 14,
          runSpacing: 10,
          children: [
            for (final item
                in usesTouchControls
                    ? const [
                        ('LEFT THUMB', 'MOVE'),
                        ('RIGHT SWIPE', 'LOOK'),
                        ('HOLD FIRE + DRAG', 'FIRE / LOOK'),
                        ('AIM', 'ADS'),
                        ('HOLD SPRINT', 'RUN'),
                        ('CROUCH', 'STANCE'),
                        ('SWAP', 'CHANGE WEAPON'),
                      ]
                    : [
                        (
                          '${keys.label(GameAction.forward)}${keys.label(GameAction.left)}${keys.label(GameAction.backward)}${keys.label(GameAction.right)}',
                          'MOVE',
                        ),
                        (keys.label(GameAction.sprint), 'SPRINT'),
                        ('LMB / RMB', 'FIRE / AIM'),
                        (keys.label(GameAction.reload), 'RELOAD'),
                        (
                          '${keys.label(GameAction.flash)} / ${keys.label(GameAction.smoke)}',
                          'FLASH / SMOKE',
                        ),
                        (
                          '${keys.label(GameAction.interact)} / ${keys.label(GameAction.drop)}',
                          'SWAP / DROP',
                        ),
                        (keys.label(GameAction.buy), 'EQUIPMENT'),
                        (keys.label(GameAction.fireMode), 'FIRE MODE'),
                        ('ESC', 'RESUME'),
                      ])
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xff0d151a),
                  border: Border.all(color: GameColors.line),
                  borderRadius: BorderRadius.circular(3),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      item.$1,
                      style: gameText(size: 10, color: GameColors.teal),
                    ),
                    const SizedBox(width: 7),
                    Text(
                      item.$2,
                      style: gameText(size: 10, color: GameColors.muted),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ],
    ),
  );
}
