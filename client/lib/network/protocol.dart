import 'dart:convert';
import 'dart:typed_data';

const protocolVersion = 3;

class Vec3 {
  const Vec3(this.x, this.y, this.z);
  final double x, y, z;
}

class PlayerInput {
  const PlayerInput({
    required this.sequence,
    required this.tick,
    this.movement = const Vec3(0, 0, 0),
    this.yaw = 0,
    this.pitch = 0,
    this.walking = false,
    this.firing = false,
    this.reloading = false,
    this.slot = 0,
  });
  final int sequence, tick, slot;
  final Vec3 movement;
  final double yaw, pitch;
  final bool walking, firing, reloading;

  Uint8List encode() {
    final values = [movement.x, movement.y, movement.z, yaw, pitch];
    if (values.any((value) => !value.isFinite) || slot < 0 || slot > 5) {
      throw ArgumentError('Invalid player input');
    }
    final data = ByteData(35)
      ..setUint8(0, 1)
      ..setUint32(1, sequence)
      ..setUint64(5, tick);
    for (var i = 0; i < values.length; i++) {
      data.setFloat32(13 + i * 4, values[i]);
    }
    data.setUint8(
      33,
      (walking ? 1 : 0) | (firing ? 2 : 0) | (reloading ? 4 : 0),
    );
    data.setUint8(34, slot);
    return data.buffer.asUint8List();
  }
}

class PlayerState {
  const PlayerState(
    this.id,
    this.team,
    this.alive,
    this.position,
    this.yaw,
    this.pitch,
    this.weapon,
  );
  final String id;
  final int team, weapon;
  final bool alive;
  final Vec3 position;
  final double yaw, pitch;
}

class Snapshot {
  Snapshot._(
    this.tick,
    this.sequence,
    this.phase,
    this.tScore,
    this.ctScore,
    this.money,
    this.hp,
    this.armor,
    this.clip,
    this.reserve,
    this.weapon,
    this.players,
    this.velocity,
  );
  final int tick,
      sequence,
      phase,
      tScore,
      ctScore,
      money,
      hp,
      armor,
      clip,
      reserve,
      weapon;
  final List<PlayerState> players;
  final Vec3 velocity;

  factory Snapshot.decode(Uint8List bytes) {
    if (bytes.length < 39 || bytes[0] != 0x11) {
      throw const FormatException('Invalid snapshot');
    }
    final count = bytes[26];
    if (bytes.length != 27 + count * 39 + 12) {
      throw const FormatException('Invalid snapshot length');
    }
    final data = ByteData.sublistView(bytes);
    Vec3 vector(int offset) => Vec3(
      data.getFloat32(offset),
      data.getFloat32(offset + 4),
      data.getFloat32(offset + 8),
    );
    final players = <PlayerState>[];
    var offset = 27;
    for (var i = 0; i < count; i++, offset += 39) {
      players.add(
        PlayerState(
          ascii
              .decode(bytes.sublist(offset, offset + 16))
              .replaceAll('\u0000', ''),
          bytes[offset + 16],
          bytes[offset + 17] != 0,
          vector(offset + 18),
          data.getFloat32(offset + 30),
          data.getFloat32(offset + 34),
          bytes[offset + 38],
        ),
      );
    }
    return Snapshot._(
      data.getUint64(1),
      data.getUint32(9),
      bytes[13],
      data.getUint16(14),
      data.getUint16(16),
      data.getUint16(18),
      bytes[20],
      bytes[21],
      bytes[22],
      data.getUint16(23),
      bytes[25],
      List.unmodifiable(players),
      vector(offset),
    );
  }
}

Map<String, dynamic> decodeMessage(Uint8List packet) {
  if (packet.isEmpty || ![0x10, 0x12, 0x14].contains(packet[0])) {
    throw const FormatException('Invalid JSON message');
  }
  final value =
      jsonDecode(utf8.decode(packet.sublist(1))) as Map<String, dynamic>;
  if (packet[0] == 0x10 && value['protocolVersion'] != protocolVersion) {
    throw const FormatException('Incompatible protocol version');
  }
  return value;
}
