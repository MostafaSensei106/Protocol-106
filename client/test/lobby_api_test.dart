import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:protocol106_client/core/networking/dio_factory.dart';
import 'package:protocol106_client/core/networking/lobby_api.dart';
import 'package:protocol106_client/core/networking/lobby_repository.dart';
import 'package:protocol106_client/core/networking/models/lobby_models.dart';
import 'package:protocol106_client/core/error/failures.dart';
import 'package:protocol106_client/core/networking/error_type.dart';

void main() {
  test('Retrofit uses the game endpoints and serializes room input', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    final bodies = <Map<String, dynamic>>[];
    server.listen((request) async {
      expect(request.uri.path, '/api/rooms');
      request.response.headers.contentType = ContentType.json;
      if (request.method == 'POST') {
        bodies.add(
          jsonDecode(await utf8.decoder.bind(request).join())
              as Map<String, dynamic>,
        );
        request.response.statusCode = 201;
        request.response.write(
          jsonEncode({
            'id': 'room01',
            'name': 'Training',
            'mapName': 'training',
          }),
        );
      } else {
        request.response.write(
          jsonEncode([
            {
              'id': 'room01',
              'name': 'Training',
              'mapName': 'training',
              'players': 0,
              'bots': 0,
              'maxPlayers': 4,
              'mode': 'training',
            },
          ]),
        );
      }
      await request.response.close();
    });
    final dio = DioFactory.create(baseUrl: 'http://127.0.0.1:${server.port}');
    addTearDown(() => dio.close(force: true));
    final repository = LobbyRepository(LobbyApi(dio));
    final created = (await repository.createRoom(const CreateRoomRequest()))
        .getOrThrow();
    expect(created.id, 'room01');
    expect(bodies.single['mode'], 'training');
    final rooms = (await repository.rooms()).getOrThrow();
    expect(rooms.single.maxPlayers, 4);
  });
  test('Laravel validation details become a typed API failure', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    server.listen((request) async {
      request.response.statusCode = 422;
      request.response.headers.contentType = ContentType.json;
      request.response.write(
        jsonEncode({
          'message': 'Invalid input',
          'errors': {
            'mode': ['Unsupported mode'],
          },
        }),
      );
      await request.response.close();
    });
    final dio = DioFactory.create(baseUrl: 'http://127.0.0.1:${server.port}');
    addTearDown(() => dio.close(force: true));
    final result = await LobbyRepository(LobbyApi(dio))
        .createRoom(const CreateRoomRequest());
    result.when(
      success: (_) => fail('expected failure'),
      failure: (error) {
        expect(error, isA<ApiFailure>());
        expect(error.message, 'Unsupported mode');
        expect((error as ApiFailure).errorType, ErrorType.clientError);
      },
    );
  });
}
