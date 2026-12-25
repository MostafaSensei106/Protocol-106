import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:flutter/services.dart';

import '../../../game/session/game_launch.dart';
import '../../../widgets/game_button.dart';
import '../../../widgets/game_layout.dart';
import '../../../widgets/operation_backdrop.dart';

class GameLobbyPage extends StatefulWidget {
  const GameLobbyPage({
    super.key,
    this.onDeploy,
    this.onSettings,
    this.initialSetup = false,
  });
  final ValueChanged<GameLaunch>? onDeploy;
  final VoidCallback? onSettings;
  final bool initialSetup;
  @override
  State<GameLobbyPage> createState() => _GameLobbyPageState();
}

class _GameLobbyPageState extends State<GameLobbyPage> {
  late bool _setup = widget.initialSetup;
  GameMap _map = GameMap.defaultMap;
  GameMode _mode = GameMode.training;

  void _settings() {
    if (widget.onSettings case final callback?) {
      callback();
    } else {
      Navigator.of(context).pushNamed('/settings');
    }
  }

  void _deploy() {
    final launch = GameLaunch(map: _map, mode: _mode);
    if (widget.onDeploy case final callback?) {
      callback(launch);
    } else {
      Navigator.of(context).pushNamed('/mission', arguments: launch);
    }
  }

  @override
  Widget build(BuildContext context) => OperationBackdrop(
    facility: _setup,
    dim: _setup,
    child: SafeArea(
      child: LayoutBuilder(
        builder: (context, bounds) {
          final compact = bounds.maxWidth < 900;
          final padding = compact ? 20.0 : 42.0;
          return SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(padding, 24, padding, 20),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1440),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _header(compact),
                    if (_setup) ...[
                      const SizedBox(height: 36),
                      _deployment(bounds.maxWidth - padding * 2),
                    ] else
                      _home(bounds, compact),
                    const SizedBox(height: 20),
                    Container(
                      height: 1,
                      color: GameColors.line.withValues(alpha: .6),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Container(width: 5, height: 5, color: GameColors.teal),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'LOCAL OPERATIONS  /  READY',
                            style: gameText(
                              size: 10,
                              color: GameColors.muted,
                              spacing: 1.5,
                            ),
                          ),
                        ),
                        Text(
                          'PROTOCOL 106',
                          style: gameText(
                            size: 10,
                            color: GameColors.muted,
                            spacing: 2,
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
  );

  Widget _header(bool compact) => Row(
    children: [
      const ProtocolBrand(),
      if (!compact) ...[
        const SizedBox(width: 42),
        Text('OPERATIONS', style: gameText(size: 12, spacing: 2)),
        const SizedBox(width: 24),
        Text(
          'FIELD READINESS',
          style: gameText(size: 12, color: GameColors.muted, spacing: 2),
        ),
      ],
      const Spacer(),
      GameButton(label: 'SETTINGS', onPressed: _settings, compact: true),
    ],
  );

  Widget _home(BoxConstraints bounds, bool compact) {
    final landscape = bounds.maxWidth >= 650;
    final short = bounds.maxHeight < 500;
    final identity = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Container(width: 22, height: 2, color: GameColors.accent),
            const SizedBox(width: 10),
            Flexible(
              child: Text(
                usesTouchControls
                    ? 'READY FOR DEPLOYMENT'
                    : 'PRECISION. UNDER PRESSURE.',
                style: gameText(size: 11, color: GameColors.teal, spacing: 2),
              ),
            ),
          ],
        ),
        SizedBox(height: short ? 12 : 24),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            'PROTOCOL',
            style: gameText(
              size: short
                  ? 48
                  : compact
                  ? 66
                  : 91,
              weight: FontWeight.w700,
              spacing: 3,
            ).copyWith(height: .9),
          ),
        ),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            '106',
            style: gameText(
              size: short
                  ? 66
                  : compact
                  ? 108
                  : 154,
              weight: FontWeight.w700,
              spacing: -3,
            ).copyWith(height: .95),
          ),
        ),
        SizedBox(height: short ? 10 : 22),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 370),
          child: Text(
            'Every movement intentional. Every shot decisive.',
            style: gameText(
              size: short ? 13 : 17,
              color: GameColors.muted,
              spacing: .3,
            ).copyWith(height: 1.5),
          ),
        ),
        SizedBox(height: short ? 16 : 30),
        SizedBox(
          width: short ? 230 : 290,
          child: GameButton(
            label: 'PLAY GAME  →',
            primary: true,
            onPressed: () => setState(() => _setup = true),
          ),
        ),
        if (!short) ...[
          const SizedBox(height: 18),
          Text(
            'TRAINING  /  TIME TRIAL  /  TACTICAL RANGE',
            style: gameText(size: 10, color: GameColors.muted, spacing: 1.1),
          ),
        ],
      ],
    );
    final intel = _featured(short);
    return Padding(
      padding: EdgeInsets.only(top: short ? 22 : 40),
      child: landscape
          ? SizedBox(
              height: math.max(
                short ? 280 : 440,
                bounds.maxHeight - (short ? 156 : 190),
              ),
              child: Row(
                crossAxisAlignment: short
                    ? CrossAxisAlignment.start
                    : CrossAxisAlignment.center,
                children: [
                  Expanded(flex: 6, child: identity),
                  const SizedBox(width: 32),
                  Expanded(
                    flex: 4,
                    child: Align(
                      alignment: Alignment.bottomRight,
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          maxWidth: short ? 270 : 330,
                        ),
                        child: intel,
                      ),
                    ),
                  ),
                ],
              ),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 30),
                identity,
                const SizedBox(height: 40),
                intel,
              ],
            ),
    );
  }

  Widget _featured(bool short) => ClipPath(
    clipper: const TacticalCorner(cut: 14),
    child: Container(
      decoration: BoxDecoration(
        color: GameColors.panel,
        border: Border.all(color: GameColors.line.withValues(alpha: .8)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          AspectRatio(
            aspectRatio: short ? 2.8 : 2.1,
            child: _MapImage(map: _map),
          ),
          Container(height: 2, color: GameColors.accent),
          Padding(
            padding: EdgeInsets.all(short ? 12 : 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'FIELD DOSSIER  /  001',
                  style: gameText(size: 10, color: GameColors.teal, spacing: 2),
                ),
                const SizedBox(height: 6),
                Text(
                  _map.name,
                  style: gameText(
                    size: short ? 22 : 28,
                    weight: FontWeight.w700,
                    spacing: 1,
                  ),
                ),
                if (!short) ...[
                  const SizedBox(height: 6),
                  Text(
                    'Industrial shooting house. Moving targets. Open-air practice lanes.',
                    style: gameText(
                      size: 13,
                      color: GameColors.muted,
                    ).copyWith(height: 1.5),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'M4A1  /  M1911    •    LOCAL PLAY',
                    style: gameText(size: 10, spacing: 1),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    ),
  );

  Widget _deployment(double width) {
    final columns = width >= 850
        ? 3
        : width >= 570
        ? 2
        : 1;
    final cardWidth = (width - 16 * (columns - 1)) / columns;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'YOUR NEXT OPERATION',
                    style: gameText(
                      size: 11,
                      color: GameColors.teal,
                      spacing: 2,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'DEPLOYMENT',
                    style: gameText(
                      size: width < 500 ? 36 : 52,
                      weight: FontWeight.w700,
                      spacing: 1,
                    ),
                  ),
                ],
              ),
            ),
            GameButton(
              label: 'BACK',
              compact: true,
              onPressed: () => setState(() => _setup = false),
            ),
          ],
        ),
        const SizedBox(height: 28),
        _section('01', 'CHOOSE YOUR OPERATION'),
        const SizedBox(height: 16),
        Wrap(
          spacing: 16,
          runSpacing: 16,
          children: [
            for (final mode in GameMode.values.where((mode) => mode.available))
              SizedBox(
                width: cardWidth,
                child: _Choice(
                  selected: _mode == mode,
                  label: mode.label,
                  description: mode.description,
                  number: '0${mode.index + 1}',
                  onTap: () => setState(() => _mode = mode),
                ),
              ),
          ],
        ),
        const SizedBox(height: 32),
        _section('02', 'SELECT YOUR GROUND'),
        const SizedBox(height: 16),
        if (width >= 900)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(width: 360, child: _mapChoices(360)),
              const SizedBox(width: 24),
              Expanded(child: _launchSummary()),
            ],
          )
        else ...[
          _mapChoices(width),
          const SizedBox(height: 28),
          _launchSummary(),
        ],
      ],
    );
  }

  Widget _mapChoices(double width) => Wrap(
    spacing: 16,
    runSpacing: 16,
    children: [
      for (final map in [...GameMap.catalog, if (_map.id == 'custom') _map])
        SizedBox(
          width: width < 570 ? width : math.min(width, 380),
          child: _Choice(
            selected: _map.id == map.id,
            label: map.name,
            description: map.subtitle,
            image: AspectRatio(aspectRatio: 2.5, child: _MapImage(map: map)),
            onTap: () => setState(() => _map = map),
          ),
        ),
    ],
  );

  Widget _launchSummary() => Container(
    padding: const EdgeInsets.all(22),
    decoration: const BoxDecoration(
      color: GameColors.panel,
      border: Border(left: BorderSide(color: GameColors.accent, width: 3)),
    ),
    child: LayoutBuilder(
      builder: (context, constraints) {
        final summary = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${_map.name}  /  ${_mode.label}',
              style: gameText(size: 22, weight: FontWeight.w700),
            ),
            const SizedBox(height: 7),
            Text(
              _map.description,
              style: gameText(
                size: 13,
                color: GameColors.muted,
              ).copyWith(height: 1.5),
            ),
          ],
        );
        final button = SizedBox(
          width: constraints.maxWidth < 550 ? double.infinity : 210,
          child: GameButton(
            label: 'DEPLOY  →',
            primary: true,
            onPressed: _deploy,
          ),
        );
        return constraints.maxWidth < 550
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [summary, const SizedBox(height: 22), button],
              )
            : Row(
                children: [
                  Expanded(child: summary),
                  const SizedBox(width: 28),
                  button,
                ],
              );
      },
    ),
  );

  Widget _section(String number, String title) => Row(
    children: [
      Text(
        number,
        style: gameText(
          size: 12,
          color: GameColors.accent,
          weight: FontWeight.w600,
        ),
      ),
      const SizedBox(width: 12),
      Text(title, style: gameText(size: 11, spacing: 2)),
      const SizedBox(width: 16),
      Expanded(child: Container(height: 1, color: GameColors.line)),
    ],
  );
}

class _MapImage extends StatelessWidget {
  const _MapImage({required this.map});
  final GameMap map;
  @override
  Widget build(BuildContext context) => Image.asset(
    map.preview.isEmpty ? 'assets/ui/training_facility.png' : map.preview,
    fit: BoxFit.cover,
    cacheWidth: 960,
    excludeFromSemantics: true,
    errorBuilder: (_, error, stack) =>
        const ColoredBox(color: GameColors.panel),
  );
}

class _Choice extends StatelessWidget {
  const _Choice({
    required this.selected,
    required this.label,
    required this.description,
    required this.onTap,
    this.image,
    this.number,
  });
  final bool selected;
  final String label, description;
  final VoidCallback onTap;
  final Widget? image;
  final String? number;
  @override
  Widget build(BuildContext context) => Semantics(
    selected: selected,
    button: true,
    label: label,
    child: FocusableActionDetector(
      shortcuts: const {
        SingleActivator(LogicalKeyboardKey.enter): ActivateIntent(),
        SingleActivator(LogicalKeyboardKey.space): ActivateIntent(),
      },
      actions: {
        ActivateIntent: CallbackAction<ActivateIntent>(
          onInvoke: (_) {
            onTap();
            return null;
          },
        ),
      },
      mouseCursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: onTap,
        child: ClipPath(
          clipper: const TacticalCorner(cut: 12),
          child: Container(
            constraints: number == null
                ? null
                : const BoxConstraints(minHeight: 142),
            decoration: BoxDecoration(
              color: selected ? const Color(0xef263c49) : GameColors.panel,
              border: Border(
                left: BorderSide(
                  color: selected ? GameColors.accent : GameColors.line,
                  width: 3,
                ),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ?image,
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (number != null) ...[
                        Text(
                          number!,
                          style: gameText(
                            size: 11,
                            color: selected
                                ? GameColors.accent
                                : GameColors.muted,
                            spacing: 2,
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],
                      Text(
                        '${selected ? '▸  ' : ''}$label',
                        style: gameText(
                          size: 17,
                          weight: FontWeight.w600,
                          color: selected ? GameColors.ink : GameColors.muted,
                          spacing: 1.2,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        description,
                        style: gameText(
                          size: 13,
                          color: GameColors.muted,
                          spacing: .3,
                        ).copyWith(height: 1.5),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
