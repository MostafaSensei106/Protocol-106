import 'package:freezed_annotation/freezed_annotation.dart';

part 'lobby_models.freezed.dart';
part 'lobby_models.g.dart';

@freezed
abstract class ServerHealth with _$ServerHealth {
  const factory ServerHealth({
    required String status,
    required int tickRate,
    required int protocolVersion,
  }) = _ServerHealth;
  factory ServerHealth.fromJson(Map<String, dynamic> json) =>
      _$ServerHealthFromJson(json);
}

@freezed
abstract class RoomSummary with _$RoomSummary {
  const factory RoomSummary({
    required String id,
    required String name,
    required String mapName,
    required int players,
    required int bots,
    required int maxPlayers,
    required String mode,
  }) = _RoomSummary;
  factory RoomSummary.fromJson(Map<String, dynamic> json) =>
      _$RoomSummaryFromJson(json);
}

@freezed
abstract class CreateRoomRequest with _$CreateRoomRequest {
  const factory CreateRoomRequest({
    @Default('Training') String name,
    @Default('training') String mode,
    @Default('training') String mapName,
    @Default(false) bool friendlyFire,
    @Default(true) bool infiniteMoney,
  }) = _CreateRoomRequest;
  factory CreateRoomRequest.fromJson(Map<String, dynamic> json) =>
      _$CreateRoomRequestFromJson(json);
}

@freezed
abstract class CreatedRoom with _$CreatedRoom {
  const factory CreatedRoom({
    required String id,
    required String name,
    required String mapName,
  }) = _CreatedRoom;
  factory CreatedRoom.fromJson(Map<String, dynamic> json) =>
      _$CreatedRoomFromJson(json);
}
