import '../constants/types/type_def.dart';
import 'api_executor/api_executor.dart';
import 'lobby_api.dart';
import 'models/lobby_models.dart';
import 'request_deduplicator.dart';

class LobbyRepository {
  LobbyRepository(this.api);
  final LobbyApi api;
  final _requests = RequestDeduplicator();

  Future<ApiResult<List<RoomSummary>>> rooms() => ApiExecutor.execute(
    action: () => _requests.run(key: 'rooms', action: api.rooms),
  );
  Future<ApiResult<CreatedRoom>> createRoom(CreateRoomRequest request) =>
      ApiExecutor.execute(action: () => api.createRoom(request));
}
