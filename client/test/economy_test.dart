import 'package:flutter_test/flutter_test.dart';
import 'package:protocol106_client/game/economy/purchase_service.dart';
import 'package:protocol106_client/game/player/player_account.dart';
import 'package:protocol106_client/game/session/game_session.dart';
import 'package:protocol106_client/game/weapons/weapon_definition.dart';
import 'package:protocol106_client/features/training/game/weapon_state.dart';
import 'package:protocol106_client/features/training/game/training_cubit.dart';

const allowed = (round: 1, inZone: true, buyTime: true);

void main() {
  test(
    'Purchases and refunds are atomic, command replay never repeats effects',
    () {
      final actor = PlayerAccount();
      final shop = PurchaseService(actor);
      final result = shop.buy('1', 'smoke', allowed);
      expect(result.applied, isTrue);
      expect(actor.wallet.balance, 500);
      expect(actor.count('smoke'), 1);
      expect(shop.buy('1', 'flash', allowed).applied, isFalse);
      expect(actor.count('flash'), 0);
      expect(actor.wallet.balance, 500);
      expect(shop.buy('2', 'smoke', allowed).status, PurchaseStatus.capacity);
      expect(shop.refund('3', result.receipt!.id, allowed).applied, isTrue);
      expect(shop.refund('3', result.receipt!.id, allowed).applied, isFalse);
      expect(
        shop.refund('4', result.receipt!.id, allowed).status,
        PurchaseStatus.notRefundable,
      );
      expect(actor.wallet.balance, 800);
      expect(actor.utility, isEmpty);
    },
  );

  test(
    'Money, zones, time, team, death and previous-round receipts are enforced',
    () {
      final actor = PlayerAccount();
      final shop = PurchaseService(actor);
      expect(shop.buy('a', 'm4a1', allowed).status, PurchaseStatus.funds);
      expect(
        shop.buy('b', 'flash', (round: 1, inZone: false, buyTime: true)).status,
        PurchaseStatus.outsideZone,
      );
      expect(
        shop.buy('c', 'flash', (round: 1, inZone: true, buyTime: false)).status,
        PurchaseStatus.expired,
      );
      expect(shop.buy('d', 'kit', allowed).status, PurchaseStatus.wrongTeam);
      expect(
        shop.buy('e', 'helmet', allowed).status,
        PurchaseStatus.requiresArmor,
      );
      final bought = shop.buy('f', 'flash', allowed).receipt!;
      actor.consumeUtility('flash');
      expect(shop.refundable(bought, allowed), isFalse);
      actor.vitals.damage(1000);
      expect(shop.buy('g', 'flash', allowed).status, PurchaseStatus.dead);
      shop.beginRound(2);
      expect(shop.buy('h', 'flash', allowed).status, PurchaseStatus.staleRound);
      expect(
        shop.refundable(bought, (round: 2, inZone: true, buyTime: true)),
        isFalse,
      );
      expect(actor.wallet.balance, 600);
    },
  );

  test('Replacement drops actual instance once; use/drop prevents refund', () {
    final actor = PlayerAccount()..wallet.credit(15000);
    final shop = PurchaseService(actor);
    final first = shop.buy('1', 'm4a1', allowed).receipt!;
    final second = shop.buy('2', 'scarl', allowed);
    expect(second.dropped, same(first.weapon));
    expect(first.weapon!.dropped, isTrue);
    expect(shop.buy('2', 'scarl', allowed).dropped, isNull);
    expect(actor.weapons, [second.receipt!.weapon]);
    expect(shop.refundable(first, allowed), isFalse);
    second.receipt!.weapon!.used = true;
    expect(shop.refundable(second.receipt!, allowed), isFalse);
    expect(actor.wallet.balance, 9900);
  });

  test('Protection refunds respect dependencies and actual damage', () {
    final actor = PlayerAccount()..wallet.credit(2000);
    final shop = PurchaseService(actor);
    final armor = shop.buy('1', 'armor', allowed).receipt!;
    final helmet = shop.buy('2', 'helmet', allowed).receipt!;
    expect(shop.refundable(armor, allowed), isFalse);
    expect(shop.refund('3', helmet.id, allowed).applied, isTrue);
    expect(shop.refund('4', armor.id, allowed).applied, isTrue);
    final next = shop.buy('5', 'armor', allowed).receipt!;
    final result = actor.vitals.damage(40);
    expect(result, (healthLost: 20, armorLost: 10, died: false));
    expect(actor.vitals.health, 80);
    expect(actor.vitals.armor, 90);
    expect(shop.refundable(next, allowed), isFalse);
    final death = actor.vitals.damage(1000, region: HitRegion.head);
    expect(death.died, isTrue);
    expect(actor.vitals.damage(1000).died, isFalse);
    expect(() => actor.vitals.damage(double.nan), throwsArgumentError);
  });

  test(
    'Magazine reload commits once; switching and dropping never refill ammo',
    () {
      final instance = WeaponInstance(
        'one',
        WeaponDefinition.forType(WeaponType.rifle),
        ammo: 7,
        reserve: 2,
      );
      final gun = WeaponState()..bind(instance);
      gun.reload();
      gun.step(.5, trigger: false);
      gun.bind(null);
      gun.bind(instance);
      expect(instance.ammo, 7);
      expect(instance.reserve, 2);
      gun.reload();
      gun.step(WeaponType.rifle.reloadSeconds * .7, trigger: false);
      expect(instance.ammo, WeaponType.rifle.magazine);
      expect(instance.reserve, 1);
      gun.bind(null);
      gun.bind(instance);
      expect(instance.reserve, 1);
      gun.step(1, trigger: true);
      expect(instance.ammo, WeaponType.rifle.magazine - 1);
      gun.reload();
      gun.step(5, trigger: false);
      expect(instance.reserve, 0);
      gun.step(1, trigger: true);
      gun.reload();
      expect(gun.reloading, isFalse);
      expect(instance.ammo, WeaponType.rifle.magazine - 1);
    },
  );

  test('Shell reload inserts finite shells and can be interrupted without duplication', () {
    final instance = WeaponInstance(
      'shell',
      WeaponDefinition.forType(WeaponType.shotgun),
      ammo: 0,
      reserve: 3,
    );
    final gun = WeaponState()
      ..bind(instance)
      ..reload();
    gun.step(WeaponType.shotgun.reloadSeconds * .4, trigger: false);
    expect(instance.ammo, 1);
    expect(instance.reserve, 2);
    expect(gun.step(.01, trigger: true), isTrue);
    expect(instance.ammo, 0);
    expect(gun.reloading, isFalse);
    gun.reload();
    gun.step(10, trigger: false);
    expect(instance.ammo, 2);
    expect(instance.reserve, 0);
    expect(instance.used, isTrue);
  });

  test(
    'Round settlement is once-only and loss/win counter changes are bounded',
    () {
      final session = GameSession()..reset(tactical: true);
      expect(session.player.wallet.balance, 800);
      expect(session.phase, RoundPhase.freeze);
      for (var i = 0; i < 150; i++) {
        session.advance(.1);
      }
      expect(session.phase, RoundPhase.live);
      session.finishRound(false);
      session.finishRound(true);
      expect(session.player.wallet.balance, 2700);
      expect(session.lost, 1);
      expect(session.won, 0);
      session.advance(5);
      expect(session.round, 2);
      expect(session.phase, RoundPhase.freeze);
      expect(session.player.weapons.length, 1);
      session.advance(15);
      session.finishRound(false);
      expect(session.player.wallet.balance, 5100);
    },
  );

  test('Gameplay shop blocks combat/movement, keeps clock running and pauses safely', () {
    final game = TrainingCubit();
    addTearDown(game.close);
    game.startTacticalRange();
    game.start();
    expect(game.state.money, 800);
    expect(game.weapon.type, WeaponType.pistol);
    expect(game.pickups, isEmpty);
    game.setBuyOpen(true);
    final receipt = game.buy('one', 'flash').receipt!;
    game.input.forward = 1;
    game.input.firing = true;
    final position = game.player.position.clone();
    for (var i = 0; i < 151; i++) {
      game.advance(.1);
    }
    expect(game.session.phase, RoundPhase.live);
    expect(game.shots, 0);
    expect(game.player.position.x, position.x);
    expect(game.player.position.z, position.z);
    expect(game.state.flashCount, 1);
    expect(game.refund('refund', receipt.id).applied, isTrue);
    game.pause();
    final clock = game.session.phaseSeconds;
    game.advance(10);
    expect(game.session.phaseSeconds, clock);
    expect(game.buy('paused', 'smoke').applied, isFalse);
    game.start();
    expect(game.buyOpen, isFalse);
    game.player.position.x = 10;
    expect(game.buy('far', 'flash').status, PurchaseStatus.outsideZone);
  });

  test(
    'Death drops same finite weapon instance and next round restores control',
    () {
      final game = TrainingCubit();
      addTearDown(game.close);
      game.startTacticalRange();
      game.start();
      final owned = game.weapon.instance!;
      owned.ammo = 3;
      for (var i = 0; i < 151; i++) {
        game.advance(.1);
      }
      game.takeDamage(200);
      expect(game.state.health, 0);
      expect(game.session.phase, RoundPhase.ended);
      expect(game.pickups.single.instance, same(owned));
      expect(owned.ammo, 3);
      expect(game.inventory, isEmpty);
      game.input.firing = true;
      game.advance(.1);
      expect(game.shots, 0);
      for (var i = 0; i < 51; i++) {
        game.advance(.1);
      }
      expect(game.session.round, 2);
      expect(game.session.player.vitals.health, 100);
      expect(game.weapon.type, WeaponType.pistol);
      expect(game.pickups, isEmpty);
      expect(game.state.money, 2700);
      game.startDrill();
      expect(game.session.tactical, isFalse);
      expect(game.weapon.finiteAmmo, isFalse);
      expect(game.inventory.length, 2);
    },
  );
}
