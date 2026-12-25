import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:protocol106_client/core/input/game_actions.dart';
import 'package:protocol106_client/features/training/game/player_controller.dart';
import 'package:protocol106_client/features/training/game/weapon_state.dart';

void main() {
  test('remapping preserves modifier aliases and rejects conflicts', () {
    final bindings = GameBindings();
    expect(
      bindings.held(GameAction.sprint, {LogicalKeyboardKey.shiftRight}),
      isTrue,
    );
    expect(
      () => bindings.rebind(GameAction.reload, LogicalKeyboardKey.keyW),
      throwsFormatException,
    );
    expect(
      () => bindings.rebind(GameAction.reload, LogicalKeyboardKey.escape),
      throwsFormatException,
    );
    final changed = GameBindings(
      bindings.rebind(GameAction.reload, LogicalKeyboardKey.keyT),
    );
    expect(changed.actionFor(LogicalKeyboardKey.keyT), GameAction.reload);
    expect(changed.actionFor(LogicalKeyboardKey.keyR), isNull);
    expect(GameBindings.sanitize(changed.overrides), changed.overrides);
  });

  test('a fire tap between simulation ticks is retained once', () {
    final input = GameInput();
    input.setFire(true);
    input.setFire(false);
    expect(input.firing, isFalse);
    expect(input.fireRequested, isTrue);
    final weapon = WeaponState()..switchTo(WeaponType.pistol);
    weapon.step(.3, trigger: false);
    expect(
      weapon.step(
        .01,
        trigger: input.firing,
        triggerPressed: input.fireRequested,
      ),
      isTrue,
    );
    input.fireRequested = false;
    expect(
      weapon.step(
        .3,
        trigger: input.firing,
        triggerPressed: input.fireRequested,
      ),
      isFalse,
    );
    expect(weapon.ammo, WeaponType.pistol.magazine - 1);
    input.clear();
    expect(input.fireRequested, isFalse);
  });
}
