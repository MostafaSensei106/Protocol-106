abstract final class AppConfig {
  static const title = 'Protocol 106';
  static const serverUrl = String.fromEnvironment(
    'SERVER_URL',
    defaultValue: 'http://127.0.0.1:8080',
  );
  static const simulationStep = 1 / 120;
  static const levelManifest = String.fromEnvironment('LEVEL_MANIFEST');
}
