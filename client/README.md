# Protocol 106 native client

Flutter scaffold for the game's native client. Scene rendering and game controls are intentionally left for client development. Flutter Scene 0.24.6 is installed. Flutter GPU is permanently enabled in the platform runners. The asset build hook compiles GLB models and textures from assets/ into flutter_scene_generated/.

Run `flutter pub get`, then `flutter run`. No web target is configured.

`lib/network/protocol.dart` encodes protocol-v3 inputs and decodes XYZ snapshots and JSON welcome/combat/match frames. `lib/network/game_connection.dart` provides the native WebSocket connection using `dart:io`. See [../PROTOCOL.md](../PROTOCOL.md) for the complete contract.

Original game assets are under `assets/resources/`; provenance and licensed source archives are retained. Read [THIRD_PARTY_ASSETS.md](THIRD_PARTY_ASSETS.md) before distributing assets. Original GLB sources are preserved; Flutter Scene converts them at build time.
