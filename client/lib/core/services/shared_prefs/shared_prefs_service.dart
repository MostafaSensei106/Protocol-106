import 'dart:convert';
import 'dart:developer';

import 'package:shared_preferences/shared_preferences.dart';

import 'base_pref_storage_service.dart';

class SharedPrefsService implements BasePrefStorageService {
  const SharedPrefsService(this._prefs);
  final SharedPreferences _prefs;

  @override
  Future<T?> getData<T>({required String key}) async {
    try {
      final value = _prefs.get(key);
      if (value == null) return null;

      if (value is T) return value as T;

      // Handling String List specifically
      if (value is List && T == <String>[].runtimeType) {
        return value.cast<String>() as T;
      }

      // Handling JSON String decoding for Maps/Objects
      if (value is String) {
        try {
          final decoded = jsonDecode(value);
          if (decoded is T) return decoded;
        } catch (error, stackTrace) {
          // Not a JSON string (or a different shape): expected for plain
          // string values, so log at debug level and fall through to null.
          log(
            'SharedPrefsService.getData: value for "$key" is not JSON',
            name: 'SharedPrefsService',
            error: error,
            stackTrace: stackTrace,
            level: 500,
          );
        }
      }

      return null;
    } catch (error, stackTrace) {
      // Storage read failures must not crash callers; surface them in logs
      // instead of swallowing them silently.
      log(
        'SharedPrefsService.getData failed for "$key"',
        name: 'SharedPrefsService',
        error: error,
        stackTrace: stackTrace,
      );
      return null;
    }
  }

  @override
  Future<bool> setData<T>({required String key, required T value}) async {
    if (value is String) {
      return _write(key, () => _prefs.setString(key, value));
    } else if (value is int) {
      return _write(key, () => _prefs.setInt(key, value));
    } else if (value is bool) {
      return _write(key, () => _prefs.setBool(key, value));
    } else if (value is double) {
      return _write(key, () => _prefs.setDouble(key, value));
    } else if (value is List<String>) {
      return _write(key, () => _prefs.setStringList(key, value));
    } else if (value is Map || value is List) {
      // Encode complex types / JSON to String automatically
      return _write(key, () => _prefs.setString(key, jsonEncode(value)));
    } else {
      throw ArgumentError(
        'Unsupported SharedPreferences type: ${value.runtimeType}',
      );
    }
  }

  @override
  Future<bool> removeData({required String key}) {
    return _write(key, () => _prefs.remove(key));
  }

  @override
  Future<bool> clearAll() {
    return _write('*', _prefs.clear);
  }

  /// Runs a SharedPreferences write, logging (instead of silently dropping)
  /// platform failures and reporting them through the `bool` result contract.
  Future<bool> _write(String key, Future<bool> Function() write) async {
    try {
      return await write();
    } catch (error, stackTrace) {
      log(
        'SharedPrefsService: write failed for "$key"',
        name: 'SharedPrefsService',
        error: error,
        stackTrace: stackTrace,
      );
      return false;
    }
  }
}
