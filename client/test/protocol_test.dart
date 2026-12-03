import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:protocol106_client/core/networking/protocol.dart';

void main() {
  test('Input uses the server v3 XYZ layout', () {
    final bytes = const PlayerInput(
      sequence: 7,
      tick: 99,
      movement: Vec3(1, -1, 0.5),
      yaw: 0.25,
      pitch: -0.5,
      firing: true,
      slot: 4,
    ).encode();
    final data = ByteData.sublistView(bytes);
    expect(bytes.length, 35);
    expect(data.getUint32(1), 7);
    expect(data.getUint64(5), 99);
    expect(data.getFloat32(21), 0.5);
    expect(data.getFloat32(25), 0.25);
    expect(data.getFloat32(29), -0.5);
    expect(bytes[33], 2);
    expect(bytes[34], 4);
  });
  test('Snapshot decodes player altitude, pitch and local XYZ velocity', () {
    final data = ByteData(78)
      ..setUint8(0, 0x11)
      ..setUint8(26, 1)
      ..setFloat32(53, 123)
      ..setFloat32(61, 0.5)
      ..setFloat32(74, -40);
    final snapshot = Snapshot.decode(data.buffer.asUint8List());
    expect(snapshot.players.single.position.z, 123);
    expect(snapshot.players.single.pitch, 0.5);
    expect(snapshot.velocity.z, -40);
  });
  test('Truncated snapshots and non-finite inputs are rejected', () {
    expect(() => Snapshot.decode(Uint8List(27)), throwsFormatException);
    expect(
      () => PlayerInput(sequence: 0, tick: 0, pitch: double.nan).encode(),
      throwsArgumentError,
    );
  });
}
