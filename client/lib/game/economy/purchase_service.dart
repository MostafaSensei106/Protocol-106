import '../player/player_account.dart';
import '../weapons/weapon_definition.dart';
import '../weapons/weapon_type.dart';

enum ShopKind { weapon, flash, smoke, armor, helmet, defuseKit }

final class ShopItem {
  const ShopItem(this.id, this.label, this.price, this.kind, {this.weapon});
  final String id, label;
  final int price;
  final ShopKind kind;
  final WeaponDefinition? weapon;
  static final catalog = List<ShopItem>.unmodifiable([
    for (final weapon in WeaponDefinition.catalog)
      ShopItem(
        weapon.id,
        weapon.type.label,
        weapon.price,
        ShopKind.weapon,
        weapon: weapon,
      ),
    const ShopItem('flash', 'FLASHBANG', 200, ShopKind.flash),
    const ShopItem('smoke', 'SMOKE', 300, ShopKind.smoke),
    const ShopItem('armor', 'KEVLAR', 650, ShopKind.armor),
    const ShopItem('helmet', 'HELMET', 350, ShopKind.helmet),
    const ShopItem('kit', 'DEFUSE KIT', 400, ShopKind.defuseKit),
  ]);
}

enum PurchaseStatus {
  success,
  unavailable,
  dead,
  outsideZone,
  expired,
  funds,
  alreadyOwned,
  capacity,
  requiresArmor,
  wrongTeam,
  notRefundable,
  staleRound,
  commandLimit,
}

extension PurchaseMessage on PurchaseStatus {
  String get message => switch (this) {
    PurchaseStatus.success => 'Purchase completed',
    PurchaseStatus.unavailable => 'Item unavailable',
    PurchaseStatus.dead => 'You must be alive to buy',
    PurchaseStatus.outsideZone => 'Return to your buy zone',
    PurchaseStatus.expired => 'Buy time has ended',
    PurchaseStatus.funds => 'Insufficient funds',
    PurchaseStatus.alreadyOwned => 'Already equipped',
    PurchaseStatus.capacity => 'Utility capacity reached',
    PurchaseStatus.requiresArmor => 'Buy Kevlar before a helmet',
    PurchaseStatus.wrongTeam => 'Defenders only',
    PurchaseStatus.notRefundable =>
      'Only unused purchases from this round can be refunded',
    PurchaseStatus.staleRound => 'This command belongs to another round',
    PurchaseStatus.commandLimit => 'Round purchase request limit reached',
  };
}

typedef PurchaseContext = ({int round, bool inZone, bool buyTime});

final class PurchaseReceipt {
  PurchaseReceipt(
    this.id,
    this.round,
    this.item,
    this.damageRevision,
    this.armorBefore,
    this.helmetBefore, {
    this.weapon,
    this.utility,
  });
  final String id;
  final int round, damageRevision, armorBefore;
  final bool helmetBefore;
  final ShopItem item;
  final WeaponInstance? weapon;
  final UtilityInstance? utility;
  bool refunded = false;
}

final class PurchaseResult {
  const PurchaseResult(
    this.status, {
    this.receipt,
    this.dropped,
    this.applied = false,
  });
  final PurchaseStatus status;
  final PurchaseReceipt? receipt;
  final WeaponInstance? dropped;
  final bool applied;
}

/// One service owns one actor's round ledger. No UI callback mutates the wallet.
final class PurchaseService {
  PurchaseService(this.account);
  final PlayerAccount account;
  int _round = 1, _serial = 0;
  final _commands = <String, PurchaseResult>{};
  final _receipts = <PurchaseReceipt>[];
  List<PurchaseReceipt> get receipts => List.unmodifiable(_receipts);

  void beginRound(int round) {
    _round = round;
    _commands.clear();
    _receipts.clear();
  }

  PurchaseStatus access(PurchaseContext context) {
    if (context.round != _round) return PurchaseStatus.staleRound;
    if (!account.vitals.alive) return PurchaseStatus.dead;
    if (!context.inZone) return PurchaseStatus.outsideZone;
    return context.buyTime ? PurchaseStatus.success : PurchaseStatus.expired;
  }

  PurchaseStatus availability(ShopItem item, PurchaseContext context) {
    final gate = access(context);
    if (gate != PurchaseStatus.success) return gate;
    switch (item.kind) {
      case ShopKind.weapon:
        if (account.inSlot(item.weapon!.slot)?.definition.id == item.id) {
          return PurchaseStatus.alreadyOwned;
        }
      case ShopKind.flash:
      case ShopKind.smoke:
        if (account.utility.length >= 4 ||
            account.count(item.id) >= (item.kind == ShopKind.flash ? 2 : 1)) {
          return PurchaseStatus.capacity;
        }
      case ShopKind.armor:
        if (account.vitals.armor == 100) return PurchaseStatus.alreadyOwned;
      case ShopKind.helmet:
        if (account.vitals.helmet) return PurchaseStatus.alreadyOwned;
        if (account.vitals.armor == 0) return PurchaseStatus.requiresArmor;
      case ShopKind.defuseKit:
        if (account.team != CombatTeam.defenders) {
          return PurchaseStatus.wrongTeam;
        }
        if (account.defuseKit) return PurchaseStatus.alreadyOwned;
    }
    return account.wallet.balance < item.price
        ? PurchaseStatus.funds
        : PurchaseStatus.success;
  }

  PurchaseResult buy(String commandId, String itemId, PurchaseContext context) {
    if (_commands[commandId] case final cached?) {
      return PurchaseResult(cached.status, receipt: cached.receipt);
    }
    if (_commands.length >= 256) {
      return const PurchaseResult(PurchaseStatus.commandLimit);
    }
    final items = ShopItem.catalog.where((item) => item.id == itemId);
    if (items.isEmpty) return const PurchaseResult(PurchaseStatus.unavailable);
    final item = items.first;
    final status = availability(item, context);
    if (status != PurchaseStatus.success) {
      return _remember(commandId, PurchaseResult(status));
    }
    final id = '${account.id}:${_serial++}';
    final beforeArmor = account.vitals.armor,
        beforeHelmet = account.vitals.helmet;
    WeaponInstance? weapon, dropped;
    UtilityInstance? utility;
    account.wallet.spend(item.price);
    switch (item.kind) {
      case ShopKind.weapon:
        weapon = WeaponInstance(id, item.weapon!);
        dropped = account.inSlot(item.weapon!.slot);
        if (dropped != null) dropped.dropped = true;
        account.equip(weapon);
      case ShopKind.flash:
      case ShopKind.smoke:
        utility = UtilityInstance(id, item.id);
        account.addUtility(utility);
      case ShopKind.armor:
        account.vitals.equipArmor();
      case ShopKind.helmet:
        account.vitals.equipHelmet();
      case ShopKind.defuseKit:
        account.defuseKit = true;
    }
    final receipt = PurchaseReceipt(
      id,
      _round,
      item,
      account.vitals.revision,
      beforeArmor,
      beforeHelmet,
      weapon: weapon,
      utility: utility,
    );
    _receipts.add(receipt);
    return _remember(
      commandId,
      PurchaseResult(
        PurchaseStatus.success,
        receipt: receipt,
        dropped: dropped,
        applied: true,
      ),
    );
  }

  bool refundable(PurchaseReceipt receipt, PurchaseContext context) {
    if (access(context) != PurchaseStatus.success ||
        receipt.round != _round ||
        receipt.refunded ||
        !_receipts.contains(receipt)) {
      return false;
    }
    if (receipt.weapon case final weapon?) {
      return account.weapons.contains(weapon) &&
          !weapon.used &&
          !weapon.dropped;
    }
    if (receipt.utility case final utility?) {
      return account.utility.contains(utility);
    }
    if (account.vitals.revision != receipt.damageRevision) return false;
    return switch (receipt.item.kind) {
      ShopKind.armor =>
        account.vitals.armor == 100 &&
            account.vitals.helmet == receipt.helmetBefore,
      ShopKind.helmet =>
        account.vitals.helmet && account.vitals.armor == receipt.armorBefore,
      ShopKind.defuseKit => account.defuseKit,
      _ => false,
    };
  }

  PurchaseResult refund(
    String commandId,
    String receiptId,
    PurchaseContext context,
  ) {
    if (_commands[commandId] case final cached?) {
      return PurchaseResult(cached.status, receipt: cached.receipt);
    }
    if (_commands.length >= 256) {
      return const PurchaseResult(PurchaseStatus.commandLimit);
    }
    final gate = access(context);
    if (gate != PurchaseStatus.success) {
      return _remember(commandId, PurchaseResult(gate));
    }
    final matches = _receipts.where((receipt) => receipt.id == receiptId);
    if (matches.isEmpty || !refundable(matches.first, context)) {
      return _remember(
        commandId,
        const PurchaseResult(PurchaseStatus.notRefundable),
      );
    }
    final receipt = matches.first;
    if (receipt.weapon != null) account.removeWeapon(receipt.id);
    if (receipt.utility != null) account.removeUtility(receipt.id);
    if (receipt.item.kind == ShopKind.armor ||
        receipt.item.kind == ShopKind.helmet) {
      account.vitals.restoreEquipment(
        receipt.armorBefore,
        receipt.helmetBefore,
      );
    }
    if (receipt.item.kind == ShopKind.defuseKit) account.defuseKit = false;
    receipt.refunded = true;
    account.wallet.credit(receipt.item.price);
    return _remember(
      commandId,
      PurchaseResult(PurchaseStatus.success, receipt: receipt, applied: true),
    );
  }

  PurchaseResult _remember(String id, PurchaseResult result) {
    // Retain results for the entire round; refuse more commands rather than
    // evicting a successful ID and allowing an old purchase to replay.
    _commands[id] = result;
    return result;
  }
}
