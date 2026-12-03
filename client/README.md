# Protocol 106 — Field Lab

Native Flutter first-person training sandbox built with Flutter Scene and flutter_bloc. It runs locally without starting the Go backend.

```sh
flutter pub get
dart run build_runner build
flutter run -d linux --enable-flutter-gpu
```

Use the device ID for Android, iOS, macOS or Windows. Native Flutter GPU is also enabled in the checked-in platform runners.

## Play

Enter the range from the launcher. WASD moves, Shift sprints, C slides while moving quickly on the ground, Space jumps, the mouse looks, left mouse fires, right mouse aims, and R reloads. Escape pauses and releases the mouse. Keys 1 and 2 select the two carried slots. Approach a weapon rack or dropped weapon and press F to pick it up; with two slots full this swaps the active gun. G drops the active weapon with its remaining ammunition. Dropped guns can be picked up again.

Six weapons: AK-47, M1911, M4 carbine, P90, shotgun and scout rifle. Magazines, fire cadence, damage, automatic/semi-automatic triggers, shotgun pellets and reload durations vary by weapon. Reserve ammunition is unlimited in this local training mode. Targets take damage and respawn. Cover blocks bullets and movement; jumps can land on platforms. Touch devices have move/look, fire, jump, reload, pickup, drop and switch controls.

The first-person view uses the licensed WRAD skinned arm model, with runtime grip IK and finger posing, instead of placeholder cuboids. Right mouse holds ADS; left mouse continues firing while ADS is held.

Weapon effects use Flutter Scene's particle system with Kenney sprites: muzzle flame, drifting vapor and impact sparks. Camera motion includes damped mouse look, head bob, strafing lean, recoil and landing feedback. The motion amount and look smoothing can be adjusted independently.

## Settings

Open **ALL SETTINGS** in the launcher or pause menu. Graphics, controls, audio and gameplay each have a dedicated section. Changes apply immediately and save locally through the shared preferences service.

Graphics includes low/balanced/high presets, render scale, FXAA/SMAA/MSAA, dynamic shadows, ambient occlusion, bloom, adaptive quality, frame-rate limit and exposure. Unsupported MSAA falls back through the renderer. Frame rate limits do not guarantee device performance. Audio has separate master, effects and footstep volumes; **SOUND TEST** in the range menu tests sample playback.

PBR material sources are 2K for the concrete floor and 1K for plaster, painted metal and plywood, with albedo, OpenGL normal and ARM maps. The original maps total about 10.5 MB. The scene pipeline generates the GPU texture files during a build. See [THIRD_PARTY_ASSETS.md](THIRD_PARTY_ASSETS.md) for license, URLs and source hashes.

## Layout

- `lib/core/`: settings/Cubit, error mapping, Result/API executor, Dio/Retrofit, WebSocket codec, audio and preference storage.
- `lib/features/training/game/`: fixed-step movement, collision, weapons/inventory/pickups, hitscan, scene and particles.
- `lib/features/training/presentation/`: launcher, HUD, input capture and touch controls.
- `lib/features/settings/`: dedicated settings page.
- `lib/widgets/`: shared native interface controls.

The copied application core was reduced to the reusable preferences, errors, Result, BlocObserver and networking pieces. Commerce, payment, invoice, notification and unrelated authentication/router dependencies were removed. A snapshot of the original imported core was saved under `/tmp/protocol106-core-import-1796264410` during the migration.

## Backend integration boundary

`core/networking/lobby_api.dart` is the generated Retrofit contract for the actual Go lobby endpoints. `LobbyRepository` wraps it with the reused Result/error mapping and request deduplication. `game_connection.dart` and `protocol.dart` implement native WebSocket protocol v3. Training does not call these endpoints yet. Local scene coordinates use Y up and meters; the server currently uses Z up and its existing world units. Replication must convert axes and scale rather than copying coordinates directly. See [../PROTOCOL.md](../PROTOCOL.md).

## Verify

```sh
flutter analyze
flutter test
flutter build linux --release
```

Keep sources and generated Dart models in version control. `flutter_scene_generated/` contains engine-specific outputs and is ignored by its generated rules.

## After adding native plugins

A hot reload or hot restart cannot add native plugin registration to an already-running executable. If `shared_preferences` or `flutter3d_pointer_lock` reports `MissingPluginException`, stop the app completely, run `flutter pub get`, then start a fresh `flutter run -d linux --enable-flutter-gpu` (or your native target). The pointer method channel is probed before its event stream is opened; a stale runner can use cursor movement until it is rebuilt. Linux uses a local MIT-licensed pointer plugin patch in `packages/flutter3d_pointer_lock` to receive motion from Flutter’s inner GTK event widget. X11 is preferred for unrestricted relative movement (including XWayland on Wayland desktops).
