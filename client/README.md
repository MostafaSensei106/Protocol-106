# Protocol 106 native client

Flutter scaffold for the game's native client. Scene rendering and game controls are intentionally left for client development. The selected Scene Framework has not yet been specified.

Run `flutter pub get`, then `flutter run`. No web target is configured.

`lib/network/protocol.dart` encodes protocol-v3 inputs and decodes XYZ snapshots and JSON welcome/combat/match frames. `lib/network/game_connection.dart` provides the native WebSocket connection using `dart:io`. See [../PROTOCOL.md](../PROTOCOL.md) for the complete contract.

Original game assets are under `assets/resources/`; provenance and licensed source archives are retained. Read [THIRD_PARTY_ASSETS.md](THIRD_PARTY_ASSETS.md) before distributing assets. Models are preserved in their original GLB format; scene-library-specific conversion has not been performed.
