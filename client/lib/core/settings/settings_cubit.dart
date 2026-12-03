import 'dart:convert';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../services/shared_prefs/base_pref_storage_service.dart';
import 'game_settings.dart';

class SettingsCubit extends Cubit<GameSettings> {
  SettingsCubit({this._storage})
    : super(const GameSettings());
  final BasePrefStorageService? _storage;
  Future<void> load() async {
    final value = await _storage?.getData<String>(key: 'game_settings');
    if (value == null || isClosed) return;
    try {
      final decoded = GameSettings.fromJson(
        jsonDecode(value) as Map<String, dynamic>,
      );
      emit(
        decoded.copyWith(
          sensitivity: decoded.sensitivity.clamp(0.0005, 0.006),
          volume: decoded.volume.clamp(0, 1),
          fieldOfView: decoded.fieldOfView.clamp(60, 100),
        ),
      );
    } on FormatException {
      return;
    } on TypeError {
      return;
    }
  }

  Future<void> update(GameSettings settings) async {
    emit(settings);
    await _storage?.setData(
      key: 'game_settings',
      value: jsonEncode(settings.toJson()),
    );
  }
}
