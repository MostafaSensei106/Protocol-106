# Game protocol v3

HTTP base URL: `http://HOST:8080`. Native clients can use `https` / `wss` when served through TLS.

| Endpoint | Behavior |
| --- | --- |
| `GET /api/health` | Status, tickRate=64, protocolVersion=3 |
| `GET /api/version` | Installed Laravel version |
| `GET /api/rooms` | Array of id, name, mapName, players (humans), bots, maxPlayers, mode |
| `POST /api/rooms` | JSON: optional name (max 64), mode (`competitive`/`training`), mapName (`de_dust2`/`training`), friendlyFire, infiniteMoney; returns 201 with id, name, mapName |
| `GET /ws/{roomId}?name=Player` | WebSocket upgrade; binary game frames |

Room mode defaults to competitive; map defaults to de_dust2. Training selects the training map and free equipment. Invalid room input returns 422. Unknown rooms return 404. A full room closes the upgraded socket with policy violation 1008. Native clients do not send an Origin header; browser origin checking remains enabled. Send input at 64 Hz and application pings before the 30-second idle read timeout.

All integers and IEEE754 float32 values below use **big endian**. Angles are radians. Movement values are world-space XYZ, clamped to [-1,1], with the combined vector normalized by the server. Yaw rotates in XY; positive pitch aims toward +Z. Vectors in JSON use lowercase `x`, `y`, `z`. Map wall fields retain Go names (`MinX`, `MinY`, `MinZ`, `MaxX`, `MaxY`, `MaxZ`, etc.).

## Client frames

Input `0x01`: exactly **35 bytes**.

| Offset | Type | Field |
| --- | --- | --- |
| 0 | u8 | 0x01 |
| 1 | u32 | Sequence |
| 5 | u64 | Client tick (server tick estimate) |
| 13 | f32 | Move X |
| 17 | f32 | Move Y |
| 21 | f32 | Move Z |
| 25 | f32 | Yaw |
| 29 | f32 | Pitch |
| 33 | u8 | Flags: bit 0 walking, bit 1 firing, bit 2 reloading |
| 34 | u8 | Slot: 0 unchanged, 1 primary, 2 secondary, 3 melee, 4 grenade, 5 C4 |

Non-finite values, unknown flag bits and invalid slots are rejected. Pitch is clamped to ±pi/2.

Buy `0x02`: type byte + weapon ID byte. Ping `0x03`: type byte + u64 timestamp; pong `0x13` echoes the timestamp.

## Server frames

- `0x10`: UTF-8 JSON after the type byte: welcome, protocolVersion=3, playerId, mode, tickRate, map (name, width, height, depth, upAxis="z", walls).
- `0x11`: personalized snapshot, below, at 32 Hz. Hidden enemies are omitted; teammates and self are included.
- `0x12`: UTF-8 JSON combat/actions after type byte. Combat fields: Tick, Traces, Hits, Explosions, RoundEvent. Traces include Start/End Vec3; Hits include HitPos Vec3, ShotID, AttackerID, VictimID, WeaponID, Damage, Killed, Wallbang. Action responses use `Action: {success, reason}`.
- `0x13`: pong.
- `0x14`: UTF-8 JSON match metadata (tick, phaseEndTick, reloadFinishTick, buyAllowed, mode, players, inventory, round), at 4 Hz.

Snapshot header: **27 bytes**.

| Offset | Type | Field |
| --- | --- | --- |
| 0 | u8 | 0x11 |
| 1 | u64 | Server tick |
| 9 | u32 | Last processed local input sequence |
| 13 | u8 | Phase (warmup=0, freeze=1, live=2, round end=3, match over=4) |
| 14 | u16 | T score |
| 16 | u16 | CT score |
| 18 | u16 | Local money |
| 20 | u8 | HP |
| 21 | u8 | Armor |
| 22 | u8 | Magazine ammunition |
| 23 | u16 | Reserve ammunition |
| 25 | u8 | Active weapon |
| 26 | u8 | Player record count |

Each player record: **39 bytes**, offsets relative to the record.

| Offset | Type | Field |
| --- | --- | --- |
| 0 | 16 ASCII bytes | Player ID |
| 16 | u8 | Team (spectator=0, T=1, CT=2) |
| 17 | u8 | Alive |
| 18 | f32 | Position X |
| 22 | f32 | Position Y |
| 26 | f32 | Position Z |
| 30 | f32 | Yaw |
| 34 | f32 | Pitch |
| 38 | u8 | Active weapon |

After all player records: local velocity X, Y, Z as three float32 values (**12 bytes**). Total length: `27 + count * 39 + 12`.
