import 'package:dio/dio.dart';
import 'package:retrofit/retrofit.dart';

import 'models/lobby_models.dart';

part 'lobby_api.g.dart';

@RestApi()
abstract class LobbyApi {
  factory LobbyApi(Dio dio, {String? baseUrl}) = _LobbyApi;

  @GET('/api/health')
  Future<ServerHealth> health();

  @GET('/api/rooms')
  Future<List<RoomSummary>> rooms();

  @POST('/api/rooms')
  Future<CreatedRoom> createRoom(@Body() CreateRoomRequest request);
}
