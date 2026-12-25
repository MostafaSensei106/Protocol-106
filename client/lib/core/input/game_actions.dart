import 'package:flutter/services.dart';

enum GameAction {
  forward('MOVE FORWARD', LogicalKeyboardKey.keyW),
  backward('MOVE BACKWARD', LogicalKeyboardKey.keyS),
  left('STRAFE LEFT', LogicalKeyboardKey.keyA),
  right('STRAFE RIGHT', LogicalKeyboardKey.keyD),
  sprint('SPRINT', LogicalKeyboardKey.shiftLeft),
  crouch('CROUCH', LogicalKeyboardKey.controlLeft),
  jump('JUMP', LogicalKeyboardKey.space),
  slide('SLIDE', LogicalKeyboardKey.keyC),
  reload('RELOAD', LogicalKeyboardKey.keyR),
  interact('PICK UP / SWAP WEAPON', LogicalKeyboardKey.keyF),
  drop('DROP WEAPON', LogicalKeyboardKey.keyG),
  flash('THROW FLASHBANG', LogicalKeyboardKey.keyQ),
  smoke('THROW SMOKE', LogicalKeyboardKey.keyE),
  primary('PRIMARY SLOT', LogicalKeyboardKey.digit1),
  secondary('SIDEARM SLOT', LogicalKeyboardKey.digit2),
  buy('EQUIPMENT', LogicalKeyboardKey.keyB),
  fireMode('FIRE MODE', LogicalKeyboardKey.keyV);

  const GameAction(this.label, this.defaultKey);
  final String label;
  final LogicalKeyboardKey defaultKey;
}

/// Stable logical-key IDs are saved; left/right modifier keys share a binding.
class GameBindings {
  GameBindings([Map<String, int> overrides = const {}])
    : overrides = Map.unmodifiable(overrides);
  final Map<String, int> overrides;

  static int normalize(int id) {
    if (id == LogicalKeyboardKey.shiftRight.keyId) {
      return LogicalKeyboardKey.shiftLeft.keyId;
    }
    if (id == LogicalKeyboardKey.controlRight.keyId) {
      return LogicalKeyboardKey.controlLeft.keyId;
    }
    if (id == LogicalKeyboardKey.altRight.keyId) {
      return LogicalKeyboardKey.altLeft.keyId;
    }
    return id;
  }

  int keyId(GameAction action) =>
      normalize(overrides[action.name] ?? action.defaultKey.keyId);
  LogicalKeyboardKey key(GameAction action) =>
      LogicalKeyboardKey.findKeyByKeyId(keyId(action)) ??
      LogicalKeyboardKey(keyId(action));
  GameAction? actionFor(LogicalKeyboardKey key) {
    final id = normalize(key.keyId);
    for (final action in GameAction.values) {
      if (keyId(action) == id) return action;
    }
    return null;
  }

  bool held(GameAction action, Set<LogicalKeyboardKey> keys) =>
      keys.any((key) => normalize(key.keyId) == keyId(action));

  String label(GameAction action) {
    final id = keyId(action);
    if (id == LogicalKeyboardKey.shiftLeft.keyId) return 'SHIFT';
    if (id == LogicalKeyboardKey.controlLeft.keyId) return 'CTRL';
    if (id == LogicalKeyboardKey.altLeft.keyId) return 'ALT';
    if (id == LogicalKeyboardKey.space.keyId) return 'SPACE';
    return key(action).keyLabel.toUpperCase();
  }

  static bool isReserved(LogicalKeyboardKey key) =>
      key == LogicalKeyboardKey.escape || key == LogicalKeyboardKey.f3;

  Map<String, int> rebind(GameAction action, LogicalKeyboardKey candidate) {
    if (isReserved(candidate) || candidate.keyLabel.isEmpty) {
      throw const FormatException('This key is reserved. Choose another key.');
    }
    final conflict = actionFor(candidate);
    if (conflict != null && conflict != action) {
      throw FormatException(
        'Already used for ${conflict.label.toLowerCase()}.',
      );
    }
    return {...overrides, action.name: normalize(candidate.keyId)};
  }

  static Map<String, int> sanitize(Map<String, int> input) {
    final pending = <String, int>{};
    final ids = <int>{};
    // Validate the final map together, so a saved pair of swapped keys survives.
    for (final action in GameAction.values) {
      final id = normalize(input[action.name] ?? action.defaultKey.keyId);
      final key =
          LogicalKeyboardKey.findKeyByKeyId(id) ?? LogicalKeyboardKey(id);
      if (id <= 0 || isReserved(key) || key.keyLabel.isEmpty || !ids.add(id)) {
        return const {};
      }
      if (input.containsKey(action.name)) pending[action.name] = id;
    }
    return Map.unmodifiable(pending);
  }
}
