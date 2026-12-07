import '../economy/purchase_service.dart';
import '../player/player_account.dart';
import '../weapons/weapon_definition.dart';
import '../weapons/weapon_type.dart';

enum RoundPhase { training, freeze, live, ended }

/// Offline rule clock; the renderer and input menus never advance this clock.
/// Tactical range is the integration scene for the economy before team bots.
final class GameSession {
  GameSession() {
    purchases = PurchaseService(player);
  }
  final player = PlayerAccount();
  late final PurchaseService purchases;
  RoundPhase phase = RoundPhase.training;
  int round = 1, won = 0, lost = 0, _lossCounter = 1;
  double phaseSeconds = 0;
  bool? roundWon;
  bool get tactical => phase != RoundPhase.training;
  bool get canMove => phase == RoundPhase.training || phase == RoundPhase.live;
  bool get buyTime =>
      phase == RoundPhase.freeze ||
      (phase == RoundPhase.live && phaseSeconds <= 20);
  double get remaining => switch (phase) {
    RoundPhase.training => 0,
    RoundPhase.freeze => (15 - phaseSeconds).clamp(0, 15),
    RoundPhase.live => (115 - phaseSeconds).clamp(0, 115),
    RoundPhase.ended => (5 - phaseSeconds).clamp(0, 5),
  };

  void reset({bool tactical = false}) {
    player.reset();
    round = 1;
    won = lost = 0;
    _lossCounter = 1;
    phase = tactical ? RoundPhase.freeze : RoundPhase.training;
    phaseSeconds = 0;
    roundWon = null;
    purchases.beginRound(round);
    if (tactical) _supplySidearm();
  }

  void _supplySidearm() {
    if (player.inSlot(WeaponSlot.secondary) == null) {
      player.equip(
        WeaponInstance(
          'spawn:$round',
          WeaponDefinition.forType(WeaponType.pistol),
        ),
      );
    }
  }

  void advance(double dt) {
    if (!tactical || !dt.isFinite || dt <= 0) return;
    phaseSeconds += dt;
    switch (phase) {
      case RoundPhase.freeze:
        if (phaseSeconds >= 15 - 1e-8) {
          phase = RoundPhase.live;
          phaseSeconds = 0;
        }
      case RoundPhase.live:
        if (phaseSeconds >= 115 - 1e-8) finishRound(false);
      case RoundPhase.ended:
        if (phaseSeconds >= 5 - 1e-8) {
          round++;
          phase = RoundPhase.freeze;
          phaseSeconds = 0;
          roundWon = null;
          player.vitals.respawn();
          _supplySidearm();
          purchases.beginRound(round);
        }
      case RoundPhase.training:
        break;
    }
  }

  void finishRound(bool victory) {
    if (phase != RoundPhase.live) return;
    phase = RoundPhase.ended;
    phaseSeconds = 0;
    roundWon = victory;
    if (victory) {
      won++;
      player.wallet.credit(3250);
      _lossCounter = (_lossCounter - 1).clamp(0, 4);
    } else {
      lost++;
      player.wallet.credit(1400 + _lossCounter * 500);
      _lossCounter = (_lossCounter + 1).clamp(0, 4);
    }
  }
}
