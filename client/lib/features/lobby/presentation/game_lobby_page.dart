import 'package:flutter/widgets.dart';

import '../../../game/session/game_launch.dart';
import '../../../widgets/game_button.dart';
import '../../../widgets/game_layout.dart';

class GameLobbyPage extends StatefulWidget {
  const GameLobbyPage({super.key, this.onDeploy, this.onSettings});
  final ValueChanged<GameLaunch>? onDeploy;
  final VoidCallback? onSettings;
  @override
  State<GameLobbyPage> createState() => _GameLobbyPageState();
}

class _GameLobbyPageState extends State<GameLobbyPage> {
  bool _setup = false;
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
  Widget build(BuildContext context) => ColoredBox(
    color: const Color(0xff0b1013),
    child: Stack(
      children: [
        Positioned.fill(
          child: Opacity(opacity: .35, child: _MapImage(map: _map)),
        ),
        const Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
                colors: [
                  Color(0xff0b1013),
                  Color(0xe00b1013),
                  Color(0x440b1013),
                ],
              ),
            ),
          ),
        ),
        SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final compact = constraints.maxWidth < 850;
              final mobile = usesTouchControls;
              if (mobile && !_setup) return _mobileHome(constraints);
              final choiceWidth = mobile && constraints.maxWidth > 600
                  ? (constraints.maxWidth - 56) / 2
                  : compact
                  ? constraints.maxWidth - 44
                  : 310.0;
              return SingleChildScrollView(
                padding: EdgeInsets.all(compact ? 22 : 42),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1320),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              color: GameColors.accent,
                              child: Text(
                                'P / 106',
                                style: gameText(
                                  size: 16,
                                  color: GameColors.background,
                                  weight: FontWeight.w900,
                                ),
                              ),
                            ),
                            const SizedBox(width: 18),
                            Expanded(
                              child: Text(
                                'OFFLINE OPERATIONS',
                                style: gameText(
                                  size: compact ? 10 : 12,
                                  color: GameColors.muted,
                                  spacing: 2,
                                ),
                              ),
                            ),
                            GameButton(
                              label: 'SETTINGS',
                              onPressed: _settings,
                              compact: true,
                            ),
                          ],
                        ),
                        SizedBox(
                          height: mobile
                              ? 20
                              : compact
                              ? 42
                              : 66,
                        ),
                        if (!_setup) ...[
                          Text(
                            'ENTER THE FIELD',
                            style: gameText(
                              size: 12,
                              color: GameColors.teal,
                              spacing: 3,
                            ),
                          ),
                          const SizedBox(height: 14),
                          Text(
                            'PROTOCOL\n106',
                            style: gameText(
                              size: compact ? 64 : 104,
                              spacing: -4,
                              weight: FontWeight.w900,
                            ).copyWith(height: .92),
                          ),
                          const SizedBox(height: 24),
                          ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 440),
                            child: Text(
                              'Choose your ground.\nBuild your loadout. Make every shot count.',
                              style: gameText(
                                size: 15,
                                color: GameColors.muted,
                              ).copyWith(height: 1.7),
                            ),
                          ),
                          const SizedBox(height: 32),
                          GameButton(
                            label: 'PLAY GAME  →',
                            primary: true,
                            onPressed: () => setState(() => _setup = true),
                          ),
                          const SizedBox(height: 54),
                          _featured(compact),
                        ] else ...[
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'DEPLOYMENT',
                                  style: gameText(
                                    size: compact ? 28 : 42,
                                    weight: FontWeight.w900,
                                    spacing: -1,
                                  ),
                                ),
                              ),
                              GameButton(
                                label: 'BACK',
                                compact: true,
                                onPressed: () => setState(() => _setup = false),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'Select an operation and a location.',
                            style: gameText(color: GameColors.muted),
                          ),
                          const SizedBox(height: 32),
                          Text(
                            '01  /  OPERATION',
                            style: gameText(
                              size: 11,
                              color: GameColors.teal,
                              spacing: 2,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 12,
                            runSpacing: 12,
                            children: [
                              for (final mode in GameMode.values.where(
                                (mode) => mode.available,
                              ))
                                SizedBox(
                                  width: choiceWidth,
                                  child: _Choice(
                                    selected: _mode == mode,
                                    label: mode.label,
                                    description: mode.description,
                                    onTap: () => setState(() => _mode = mode),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          Text(
                            'IN DEVELOPMENT  /  DEATHMATCH · TEAM DEATHMATCH · 3v3 ELIMINATION · DEFUSAL',
                            style: gameText(size: 10, color: GameColors.muted),
                          ),
                          const SizedBox(height: 32),
                          Text(
                            '02  /  LOCATION',
                            style: gameText(
                              size: 11,
                              color: GameColors.teal,
                              spacing: 2,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 12,
                            runSpacing: 12,
                            children: [
                              for (final map in [
                                ...GameMap.catalog,
                                if (_map.id == 'custom') _map,
                              ])
                                SizedBox(
                                  width: mobile
                                      ? choiceWidth
                                      : compact
                                      ? constraints.maxWidth - 44
                                      : 280,
                                  child: _Choice(
                                    selected: _map.id == map.id,
                                    label: map.name,
                                    description: map.subtitle,
                                    image: AspectRatio(
                                      aspectRatio: 16 / 9,
                                      child: _MapImage(map: map),
                                    ),
                                    onTap: () => setState(() => _map = map),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 30),
                          Container(
                            padding: const EdgeInsets.all(22),
                            decoration: BoxDecoration(
                              color: GameColors.panel,
                              border: Border.all(color: GameColors.line),
                            ),
                            child: Wrap(
                              alignment: WrapAlignment.spaceBetween,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              spacing: 30,
                              runSpacing: 18,
                              children: [
                                ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    maxWidth: 620,
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '${_map.name}  /  ${_mode.label}',
                                        style: gameText(
                                          size: 16,
                                          weight: FontWeight.w700,
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      Text(
                                        _map.description,
                                        style: gameText(
                                          size: 12,
                                          color: GameColors.muted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                GameButton(
                                  label: 'DEPLOY  →',
                                  primary: true,
                                  onPressed: _deploy,
                                ),
                              ],
                            ),
                          ),
                        ],
                        const SizedBox(height: 38),
                        Text(
                          'PROTOCOL 106    /    ${GameMap.catalog.length} LOCATIONS    /    LOCAL PLAY',
                          style: gameText(
                            size: 10,
                            color: GameColors.muted,
                            spacing: 1.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    ),
  );

  Widget _mobileHome(BoxConstraints constraints) {
    final landscape = constraints.maxWidth > constraints.maxHeight;
    final identity = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'READY FOR DEPLOYMENT',
          style: gameText(size: 10, color: GameColors.teal),
        ),
        const SizedBox(height: 12),
        Text(
          'PROTOCOL\n106',
          style: gameText(
            size: landscape ? 48 : 64,
            weight: FontWeight.w900,
            spacing: -2,
          ).copyWith(height: .95),
        ),
        const SizedBox(height: 12),
        Text(
          'Choose your ground. Make every shot count.',
          style: gameText(
            size: 11,
            color: GameColors.muted,
          ).copyWith(height: 1.5),
        ),
      ],
    );
    final location = Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xc0152027),
        border: Border.all(color: GameColors.line),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'TRAINING / LOCAL PLAY',
            style: gameText(size: 9, color: GameColors.teal),
          ),
          const SizedBox(height: 10),
          Text(_map.name, style: gameText(size: 22, weight: FontWeight.w800)),
          const SizedBox(height: 8),
          Text(
            _map.subtitle,
            style: gameText(size: 11, color: GameColors.muted),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: GameButton(
              label: 'PLAY GAME  →',
              primary: true,
              onPressed: () => setState(() => _setup = true),
            ),
          ),
        ],
      ),
    );
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Row(
            children: [
              Text(
                'P / 106',
                style: gameText(size: 16, weight: FontWeight.w900),
              ),
              const Spacer(),
              GameButton(
                label: 'SETTINGS',
                compact: true,
                onPressed: _settings,
              ),
            ],
          ),
          const SizedBox(height: 16),
          Expanded(
            child: SingleChildScrollView(
              child: landscape
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(child: identity),
                        const SizedBox(width: 24),
                        Expanded(child: location),
                      ],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const SizedBox(height: 32),
                        identity,
                        const SizedBox(height: 32),
                        location,
                      ],
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _featured(bool compact) => Container(
    width: compact ? double.infinity : 500,
    decoration: const BoxDecoration(
      border: Border(left: BorderSide(color: GameColors.accent, width: 3)),
    ),
    padding: const EdgeInsets.only(left: 18),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'FEATURED LOCATION',
          style: gameText(size: 10, color: GameColors.teal, spacing: 2),
        ),
        const SizedBox(height: 8),
        Text(_map.name, style: gameText(size: 24, weight: FontWeight.w700)),
        const SizedBox(height: 6),
        Text(
          _map.description,
          style: gameText(
            size: 12,
            color: GameColors.muted,
          ).copyWith(height: 1.5),
        ),
      ],
    ),
  );
}

class _MapImage extends StatelessWidget {
  const _MapImage({required this.map});
  final GameMap map;
  @override
  Widget build(BuildContext context) => Image.asset(
    map.preview.isEmpty ? 'assets/maps/parking_deck/preview.png' : map.preview,
    fit: BoxFit.cover,
    errorBuilder: (_, error, stack) => const DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xff35464a), Color(0xff152025)],
        ),
      ),
    ),
  );
}

class _Choice extends StatelessWidget {
  const _Choice({
    required this.selected,
    required this.label,
    required this.description,
    required this.onTap,
    this.image,
  });
  final bool selected;
  final String label, description;
  final VoidCallback onTap;
  final Widget? image;
  @override
  Widget build(BuildContext context) => Semantics(
    selected: selected,
    button: true,
    label: label,
    child: GestureDetector(
      onTap: onTap,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          decoration: BoxDecoration(
            color: selected ? const Color(0xf02b393b) : GameColors.panel,
            border: Border.all(
              color: selected ? GameColors.teal : GameColors.line,
              width: selected ? 2 : 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ?image,
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${selected ? '▸  ' : ''}$label',
                      style: gameText(
                        size: 13,
                        weight: FontWeight.w700,
                        color: selected ? GameColors.teal : GameColors.ink,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      description,
                      style: gameText(
                        size: 11,
                        color: GameColors.muted,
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
  );
}
