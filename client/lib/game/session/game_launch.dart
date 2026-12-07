import '../../core/config/app_config.dart';

/// Only modes with a complete runtime path may be deployed from the lobby.
enum GameMode {
  training(
    'TRAINING',
    'Free movement, all six weapons and unlimited resupply.',
  ),
  drill(
    'TIME TRIAL',
    '60 seconds. Accuracy, eliminations and a sealed result.',
  ),
  tactical(
    'TACTICAL RANGE',
    'Buy equipment. Use cover. Clear reactive targets to win rounds.',
  ),
  deathmatch(
    'DEATHMATCH',
    'Free-for-all combat with local bots.',
    available: false,
  ),
  teamDeathmatch(
    'TEAM DEATHMATCH',
    'Team combat and respawns.',
    available: false,
  ),
  elimination(
    '3v3 ELIMINATION',
    'One life. Team economy. Win the round.',
    available: false,
  ),
  defusal(
    '3v3 DEFUSAL',
    'Plant, defend or defuse the objective.',
    available: false,
  );

  const GameMode(this.label, this.description, {this.available = true});
  final String label, description;
  final bool available;
}

final class GameMap {
  const GameMap(
    this.id,
    this.name,
    this.subtitle,
    this.description, {
    this.manifest = '',
    this.preview = '',
    this.downloaded = false,
  });
  final String id, name, subtitle, description, manifest, preview;
  final bool downloaded;
  static const catalog = [
    GameMap(
      'parking_deck',
      'PARKING DECK',
      'CONCRETE / CLOSE QUARTERS',
      'A parking level with parked vehicles, columns, parapets and short flanking lanes.',
      manifest: 'assets/maps/parking_deck/level.json',
      preview: 'assets/maps/parking_deck/preview.png',
      downloaded: true,
    ),
    GameMap(
      'hill_town',
      'HILL TOWN',
      'STONE / COURTYARD',
      'Terracotta roofs, plaster façades and a fountain square with routes around hard cover.',
      manifest: 'assets/maps/hill_town/level.json',
      preview: 'assets/maps/hill_town/preview.png',
      downloaded: true,
    ),
    GameMap(
      'loading_depot',
      'LOADING DEPOT',
      'INDUSTRIAL / STORAGE',
      'Storage bays, a loading yard, pallets and service corridors.',
      manifest: 'assets/maps/loading_depot/level.json',
      preview: 'assets/maps/loading_depot/preview.png',
      downloaded: true,
    ),
    GameMap(
      'outpost',
      'RANGE 106',
      'SHOOTING HOUSE / OPEN AIR',
      'A metal shooting house with open roof strips, windows, balconies and moving black steel targets.',
    ),
  ];
  static GameMap get defaultMap => AppConfig.levelManifest.isEmpty
      ? catalog.first
      : GameMap(
          'custom',
          'CUSTOM LEVEL',
          'LOCAL / CONFIGURED',
          'Configured development level.',
          manifest: AppConfig.levelManifest,
        );
}

final class GameLaunch {
  const GameLaunch({required this.map, required this.mode});
  final GameMap map;
  final GameMode mode;
}
