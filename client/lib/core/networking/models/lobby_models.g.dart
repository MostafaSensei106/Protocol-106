// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'lobby_models.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_ServerHealth _$ServerHealthFromJson(Map<String, dynamic> json) =>
    _ServerHealth(
      status: json['status'] as String,
      tickRate: (json['tickRate'] as num).toInt(),
      protocolVersion: (json['protocolVersion'] as num).toInt(),
    );

Map<String, dynamic> _$ServerHealthToJson(_ServerHealth instance) =>
    <String, dynamic>{
      'status': instance.status,
      'tickRate': instance.tickRate,
      'protocolVersion': instance.protocolVersion,
    };

_RoomSummary _$RoomSummaryFromJson(Map<String, dynamic> json) => _RoomSummary(
  id: json['id'] as String,
  name: json['name'] as String,
  mapName: json['mapName'] as String,
  players: (json['players'] as num).toInt(),
  bots: (json['bots'] as num).toInt(),
  maxPlayers: (json['maxPlayers'] as num).toInt(),
  mode: json['mode'] as String,
);

Map<String, dynamic> _$RoomSummaryToJson(_RoomSummary instance) =>
    <String, dynamic>{
      'id': instance.id,
      'name': instance.name,
      'mapName': instance.mapName,
      'players': instance.players,
      'bots': instance.bots,
      'maxPlayers': instance.maxPlayers,
      'mode': instance.mode,
    };

_CreateRoomRequest _$CreateRoomRequestFromJson(Map<String, dynamic> json) =>
    _CreateRoomRequest(
      name: json['name'] as String? ?? 'Training',
      mode: json['mode'] as String? ?? 'training',
      mapName: json['mapName'] as String? ?? 'training',
      friendlyFire: json['friendlyFire'] as bool? ?? false,
      infiniteMoney: json['infiniteMoney'] as bool? ?? true,
    );

Map<String, dynamic> _$CreateRoomRequestToJson(_CreateRoomRequest instance) =>
    <String, dynamic>{
      'name': instance.name,
      'mode': instance.mode,
      'mapName': instance.mapName,
      'friendlyFire': instance.friendlyFire,
      'infiniteMoney': instance.infiniteMoney,
    };

_CreatedRoom _$CreatedRoomFromJson(Map<String, dynamic> json) => _CreatedRoom(
  id: json['id'] as String,
  name: json['name'] as String,
  mapName: json['mapName'] as String,
);

Map<String, dynamic> _$CreatedRoomToJson(_CreatedRoom instance) =>
    <String, dynamic>{
      'id': instance.id,
      'name': instance.name,
      'mapName': instance.mapName,
    };
