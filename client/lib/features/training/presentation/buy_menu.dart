import 'package:flutter/widgets.dart';
import 'package:flutter/services.dart';

import '../../../game/economy/purchase_service.dart';
import '../../../widgets/game_button.dart';
import '../../../widgets/game_layout.dart';
import '../game/training_cubit.dart';

/// The shop reads the ledger; only the purchase service changes equipment.
class BuyMenu extends StatefulWidget {
  const BuyMenu({super.key, required this.game, required this.onClose});
  final TrainingCubit game;
  final VoidCallback onClose;
  @override
  State<BuyMenu> createState() => _BuyMenuState();
}

class _BuyMenuState extends State<BuyMenu> {
  static int _command = 0;
  String get _nextCommand => 'shop:${_command++}';
  static const _keys = [
    LogicalKeyboardKey.digit1,
    LogicalKeyboardKey.digit2,
    LogicalKeyboardKey.digit3,
    LogicalKeyboardKey.digit4,
    LogicalKeyboardKey.digit5,
    LogicalKeyboardKey.digit6,
    LogicalKeyboardKey.digit7,
    LogicalKeyboardKey.digit8,
    LogicalKeyboardKey.digit9,
    LogicalKeyboardKey.digit0,
    LogicalKeyboardKey.keyK,
  ];
  static const _labels = [
    '1',
    '2',
    '3',
    '4',
    '5',
    '6',
    '7',
    '8',
    '9',
    '0',
    'K',
  ];
  KeyEventResult _key(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.handled;
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.escape || key == LogicalKeyboardKey.keyB) {
      widget.onClose();
      return KeyEventResult.handled;
    }
    final index = _keys.indexOf(key);
    if (index >= 0) {
      widget.game.buy(_nextCommand, ShopItem.catalog[index].id);
    } else if (key == LogicalKeyboardKey.backspace) {
      final game = widget.game;
      final receipts = game.session.purchases.receipts.where(
        (receipt) =>
            game.session.purchases.refundable(receipt, game.purchaseContext),
      );
      if (receipts.isNotEmpty) game.refund(_nextCommand, receipts.last.id);
    }
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final game = widget.game;
    final ledger = game.session.purchases;
    final account = game.session.player;
    final contextRules = game.purchaseContext;
    return Positioned.fill(
      child: Focus(
        autofocus: true,
        onKeyEvent: _key,
        child: MouseRegion(
          cursor: SystemMouseCursors.basic,
          child: ColoredBox(
            color: const Color(0xF2111922),
            child: SafeArea(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 900),
                  child: Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(20),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                'EQUIPMENT  /  \$${account.wallet.balance}',
                                style: gameText(
                                  size: usesTouchControls ? 17 : 24,
                                  weight: FontWeight.w700,
                                ),
                              ),
                            ),
                            GestureDetector(
                              onTap: widget.onClose,
                              child: Padding(
                                padding: const EdgeInsets.all(12),
                                child: Text(
                                  usesTouchControls
                                      ? 'CLOSE'
                                      : 'CLOSE  [B / ESC]',
                                  style: gameText(size: 12),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Text(game.state.roundLabel, style: gameText(size: 12)),
                      Padding(
                        padding: const EdgeInsets.all(12),
                        child: Text(
                          game.state.buyStatus,
                          style: gameText(size: 12),
                        ),
                      ),
                      Expanded(
                        child: ListView(
                          padding: const EdgeInsets.all(20),
                          children: [
                            for (final kinds in [
                              [ShopKind.weapon],
                              [ShopKind.flash, ShopKind.smoke],
                              [
                                ShopKind.armor,
                                ShopKind.helmet,
                                ShopKind.defuseKit,
                              ],
                            ]) ...[
                              Text(
                                switch (kinds.first) {
                                  ShopKind.weapon => 'WEAPONS',
                                  ShopKind.flash => 'UTILITY',
                                  _ => 'PROTECTION',
                                },
                                style: gameText(
                                  size: 12,
                                  weight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 10,
                                runSpacing: 10,
                                children: [
                                  for (final item in ShopItem.catalog.where(
                                    (item) => kinds.contains(item.kind),
                                  ))
                                    SizedBox(
                                      width: 260,
                                      child: _item(
                                        item,
                                        ledger.availability(item, contextRules),
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 20),
                            ],
                            Text(
                              usesTouchControls ? 'REFUND UNUSED PURCHASES' : 'REFUND UNUSED PURCHASES  [BACKSPACE: LAST]',
                              style: gameText(
                                size: 12,
                                weight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 10,
                              runSpacing: 10,
                              children: [
                                for (final receipt in ledger.receipts.where(
                                  (receipt) =>
                                      ledger.refundable(receipt, contextRules),
                                ))
                                  SizedBox(
                                    width: 260,
                                    child: GameButton(
                                      label:
                                          '${receipt.item.label}  +\$${receipt.item.price}',
                                      onPressed: () =>
                                          game.refund(_nextCommand, receipt.id),
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 20),
                            Text(
                              'Magazines are discarded on reload. Shotguns use individual shells.\nThe range clock continues while shopping. Freeze time blocks movement.',
                              style: gameText(size: 11),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _item(ShopItem item, PurchaseStatus status) => Opacity(
    opacity: status == PurchaseStatus.success ? 1 : .5,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GameButton(
          label:
              '${usesTouchControls ? '' : '[${_labels[ShopItem.catalog.indexOf(item)]}] '}${item.label}  \$${item.price}',
          onPressed: () => widget.game.buy(_nextCommand, item.id),
        ),
        if (status != PurchaseStatus.success)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(status.message, style: gameText(size: 10)),
          ),
      ],
    ),
  );
}
