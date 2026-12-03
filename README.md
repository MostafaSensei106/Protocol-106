# Protocol 106

Native Flutter client and Laravel for Go authoritative game server.

- `server/`: Go application, JSON lobby API, binary WebSocket transport and 64 Hz simulation.
- `client/`: native Flutter first-person training sandbox, dedicated settings, Dart protocol codec and WebSocket connection. Flutter Scene 0.24.6 is installed, with Flutter GPU enabled on all native platforms.
- `client/assets/resources/`: original models, textures, audio and license records.
- `client/third_party/sources/`: original licensed source archives.

There is no React, Inertia, Vite or browser target. Flutter platforms: Android, iOS, Linux, macOS and Windows.

## Run

```sh
cd server
cp .env.example .env # only for a new checkout
# Generate APP_KEY once for a new checkout:
go run . key:generate
go run . serve --host 0.0.0.0 --port 8080
```

In a second terminal:

```sh
cd client
flutter pub get
flutter run --enable-flutter-gpu
```

The client opens a local first-person training range with six weapons, pickup/drop, particles, sound and persistent settings. Training runs offline; backend gameplay replication is deferred. `lib/network/game_connection.dart` connects to `ws://HOST:8080/ws/ROOM_ID?name=Player`; create a room first through `POST /api/rooms`. On an Android emulator, use `10.0.2.2` for the host machine. Use the host's LAN address on a physical device. Native networking permissions are included.

Session/cache defaults use memory and queues run synchronously. Game rooms are in memory and disappear on restart. PostgreSQL is required for account migrations and the database-backed feature-test setup; game simulation itself does not use the database.

## Game backend

The migrated server retains weapons, ammunition, reloads, economy, teams, rounds, bots, training, grenades, smoke, visibility filtering and lag compensation. Positions, velocities, historical snapshots, rays and combat events use `Vec3`. Walls have XYZ bounds and sphere/AABB3D collision supports vertical separation.

Coordinates are right-handed, with XY as the ground plane and Z up. Player positions are collision-sphere centers; the lowest center height is Z=0. Imported maps retain their original XY layouts; walls are extruded by default, with optional `z` and `depth` on Tiled objects. Default world depth is 512 units. The current movement model accepts acceleration on all three axes, without gravity/jumping; bots retain grid navigation in XY at their current height. The native training client independently implements grounded movement and jumps; its Y-up meter-based coordinates must be converted when integrating with the Z-up server.

The exact client/server contract is in [PROTOCOL.md](PROTOCOL.md). The protocol is version 3; old 2D clients cannot connect correctly.

## Verify

```sh
cd server
go test ./...
go vet ./...
```

Feature tests retain `RefreshDatabase` and need PostgreSQL. Set `DATABASE_URL` to a local test-capable PostgreSQL instance; the framework creates isolated numbered test databases. Simulation and transport tests can run independently with `go test ./game/...`.

```sh
cd client
flutter analyze
flutter test
```
