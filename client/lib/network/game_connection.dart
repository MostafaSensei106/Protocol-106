import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'protocol.dart';

class GameConnection {
  GameConnection._(this._socket);
  final WebSocket _socket;
  late final Stream<Uint8List> packets = _socket.map((message) {
    if (message is! List<int>) {
      throw const FormatException('Expected a binary game packet');
    }
    return Uint8List.fromList(message);
  }).asBroadcastStream();

  static Future<GameConnection> connect(
    Uri server,
    String roomId, {
    String name = 'Player',
  }) async {
    if (!['http', 'https', 'ws', 'wss'].contains(server.scheme)) {
      throw ArgumentError('Expected an HTTP or WebSocket server URL');
    }
    final uri = server.replace(
      scheme: ['https', 'wss'].contains(server.scheme) ? 'wss' : 'ws',
      pathSegments: ['ws', roomId],
      queryParameters: {'name': name},
    );
    return GameConnection._(
      await WebSocket.connect(uri.toString())
          .timeout(const Duration(seconds: 10)),
    );
  }

  void send(PlayerInput input) => _socket.add(input.encode());
  void buy(int weaponId) {
    if (weaponId < 1 || weaponId > 255) throw ArgumentError.value(weaponId);
    _socket.add(Uint8List.fromList([2, weaponId]));
  }

  void ping(int timestamp) {
    final data = ByteData(9)
      ..setUint8(0, 3)
      ..setUint64(1, timestamp);
    _socket.add(data.buffer.asUint8List());
  }

  Future<void> close() async => _socket.close(WebSocketStatus.normalClosure);
}
