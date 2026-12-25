import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/settings/settings_cubit.dart';
import '../../../core/input/game_actions.dart';
import '../../../widgets/game_button.dart';
import '../../../widgets/game_layout.dart';
import '../game/training_state.dart';
import '../game/training_drill.dart';
import '../game/weapon_state.dart';
import 'combat_banner.dart';

class TrainingHud extends StatelessWidget {
  const TrainingHud({
    super.key,
    required this.state,
    required this.onPause,
    this.drill,
    this.onBuy,
  });
  final TrainingState state;
  final VoidCallback onPause;
  final VoidCallback? onBuy;
  final TrainingDrill? drill;

  @override
  Widget build(BuildContext context) {
    final mobile = usesTouchControls;
    final settings = context.watch<SettingsCubit>().state;
    final bindings = GameBindings(settings.keyBindings);
    final hit = state.hitMarker > 0 && settings.hitMarkers;
    return SafeArea(
      child: Stack(
        children: [
          CombatBanner(state: state),
          if (drill case final drill? when drill.phase != DrillPhase.idle)
            Positioned(
              top: mobile ? 50 : 16,
              left: mobile ? 160 : 60,
              right: mobile ? 140 : 170,
              child: IgnorePointer(
                child: Text(
                  drill.phase == DrillPhase.running
                      ? 'DRILL  ${drill.remaining.ceil()}s'
                      : 'DRILL COMPLETE  ${drill.result!.score} PTS  '
                            '${(drill.accuracy * 100).round()}%  '
                            '${drill.result!.targets} TARGETS${mobile ? '' : ' · ESC TO RETRY'}',
                  style: gameText(size: 10, color: GameColors.teal),
                ),
              ),
            ),
          if (state.notice.isNotEmpty)
            Positioned(
              top: 54,
              left: 24,
              right: 24,
              child: IgnorePointer(
                child: Text(
                  state.notice,
                  textAlign: TextAlign.center,
                  style: gameText(size: 12, color: GameColors.teal),
                ),
              ),
            ),
          if (state.smokeOpacity > 0)
            Positioned.fill(
              child: IgnorePointer(
                child: ColoredBox(
                  color: const Color(0xff768079)
                      .withValues(alpha: state.smokeOpacity),
                ),
              ),
            ),
          if (state.combatTextTime > 0)
            Positioned(
              left: MediaQuery.sizeOf(context).width / 2 + 28,
              top: MediaQuery.sizeOf(context).height / 2 - 26,
              child: IgnorePointer(
                child: Opacity(
                  opacity: (state.combatTextTime / .25).clamp(0.0, 1.0),
                  child: TweenAnimationBuilder<double>(
                    key: ValueKey(state.score),
                    tween: Tween(begin: 1.16, end: 1),
                    duration: const Duration(milliseconds: 150),
                    builder: (_, scale, child) => Transform.scale(
                      scale: scale,
                      alignment: Alignment.centerLeft,
                      child: child,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${state.lastDamage}  +${state.scoreAward}',
                          style: gameText(
                            size: 20,
                            weight: FontWeight.w800,
                            color: const Color(0xffffd352),
                          ),
                        ),
                        Text(
                          state.headshot
                              ? 'HEADSHOT'
                              : state.scoreAward >= 100
                              ? 'TARGET DOWN'
                              : 'HIT',
                          style: gameText(
                            size: 9,
                            color: const Color(0xffffd352),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          Positioned(
            top: 12,
            left: 14,
            child: GestureDetector(
              onTap: onPause,
              child: Semantics(
                button: true,
                label: 'Pause training',
                excludeSemantics: true,
                child: Padding(
                  padding: EdgeInsets.all(mobile ? 14 : 8),
                  child: Text('Ⅱ', style: gameText(size: 18)),
                ),
              ),
            ),
          ),
          Positioned(
            top: 20,
            right: 20,
            child: IgnorePointer(
              child: Text(
                '${state.score}  /  ${state.destroyed} TARGETS',
                style: gameText(size: 10, color: const Color(0xffd9e3ce)),
              ),
            ),
          ),
          if (state.tactical)
            Positioned(
              top: mobile ? 4 : 62,
              left: mobile ? 72 : 20,
              child: GestureDetector(
                onTap: onBuy,
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: mobile ? 12 : 0),
                  child: Text(
                    mobile
                        ? 'EQUIPMENT  ·  \$${state.money}'
                        : '${state.roundLabel}\n${bindings.label(GameAction.buy)}  EQUIPMENT / BUY AT SPAWN',
                    style: gameText(size: 11),
                  ),
                ),
              ),
            ),
          if (state.hurtTime > 0)
            Positioned.fill(
              child: IgnorePointer(
                child: ColoredBox(
                  color: Color.fromRGBO(180, 15, 10, state.hurtTime * .4),
                ),
              ),
            ),
          if (!mobile)
            Positioned(
              left: 20,
              bottom: 53,
              child: IgnorePointer(
                child: Text(
                  '${bindings.label(GameAction.flash)}  FLASH ${state.flashCount}     ${bindings.label(GameAction.smoke)}  SMOKE ${state.smokeCount}',
                  style: gameText(size: 10),
                ),
              ),
            ),
          if (!mobile)
            Positioned(
              left: 20,
              bottom: 16,
              child: IgnorePointer(
                child: Text(
                  '+ ${state.health}${state.tactical ? '   ARMOR ${state.armor}   \$${state.money}' : ''}',
                  style: gameText(
                    size: state.tactical ? 17 : 24,
                    weight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          if (!mobile)
            Positioned(
              right: 20,
              bottom: 16,
              child: IgnorePointer(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (var i = 0; i < state.slots.length; i++) ...[
                          if (i > 0) const SizedBox(width: 10),
                          Text(
                            '${i + 1} ${state.slots[i]}',
                            style: gameText(
                              size: 9,
                              color: state.slots[i] == state.weapon.label
                                  ? GameColors.teal
                                  : GameColors.muted,
                              weight: state.slots[i] == state.weapon.label
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${state.weapon.label}  /  ${state.fireMode}',
                      style: gameText(size: 10),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${state.ammo.toString().padLeft(2, '0')} / ${state.weapon.magazine}${state.tactical ? '  +${state.reserveAmmo} ${state.weapon == WeaponType.shotgun ? 'SHELLS' : 'MAGS'}' : ''}',
                      style: gameText(
                        size: 26,
                        weight: FontWeight.w700,
                        color: state.ammo < 6
                            ? GameColors.accent
                            : GameColors.ink,
                      ),
                    ),
                    if (state.reloading) ...[
                      const SizedBox(height: 6),
                      SizedBox(
                        width: 90,
                        height: 2,
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: FractionallySizedBox(
                            widthFactor: state.reloadProgress,
                            child: Container(color: GameColors.ink),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          if (mobile)
            Positioned(
              left: 16,
              right: 16,
              bottom: 8,
              child: IgnorePointer(child: _MobileStatus(state: state)),
            ),
          if (!state.aiming || hit)
            Center(
              child: IgnorePointer(
                child: CustomPaint(
                  size: Size.square(32 * settings.crosshairScale),
                  painter: _Crosshair(
                    hit,
                    spread: state.crosshairSpread,
                    headshot: state.headshot,
                  ),
                ),
              ),
            ),
          if (state.flashOpacity > 0)
            Positioned.fill(
              child: IgnorePointer(
                child: ColoredBox(
                  color: const Color(0xfff8fbef)
                      .withValues(alpha: state.flashOpacity.clamp(0.0, 1.0)),
                ),
              ),
            ),
          if (state.pickupPrompt.isNotEmpty)
            Align(
              alignment: const Alignment(0, .25),
              child: IgnorePointer(
                child: Container(
                  constraints: const BoxConstraints(maxWidth: 280),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  color: const Color(0x7710191e),
                  child: Text(
                    mobile
                        ? state.pickupPrompt.replaceFirst('F  ', 'PICK UP  ')
                        : state.pickupPrompt.replaceFirst(
                            'F  ',
                            '${bindings.label(GameAction.interact)}  ',
                          ),
                    textAlign: TextAlign.center,
                    style: gameText(size: 11),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _MobileStatus extends StatelessWidget {
  const _MobileStatus({required this.state});
  final TrainingState state;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.end,
    children: [
      Container(
        width: 116,
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: const Color(0x9910191e),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '+ ${state.health}',
              style: gameText(
                size: 16,
                weight: FontWeight.w800,
                color: state.health < 30 ? GameColors.accent : GameColors.ink,
              ),
            ),
            if (state.tactical)
              Text(
                'ARMOR ${state.armor}',
                style: gameText(size: 8, color: GameColors.muted),
              ),
            const SizedBox(height: 5),
            SizedBox(
              height: 3,
              child: FractionallySizedBox(
                alignment: Alignment.centerLeft,
                widthFactor: (state.health / 100).clamp(0, 1),
                child: const ColoredBox(color: GameColors.teal),
              ),
            ),
          ],
        ),
      ),
      const SizedBox(width: 12),
      Expanded(
        child: Align(
          alignment: Alignment.bottomRight,
          child: Container(
            constraints: const BoxConstraints(maxWidth: 240),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0x9910191e),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '${state.weapon.label}  /  ${state.fireMode}  ·  ${state.flashCount} FLASH / ${state.smokeCount} SMOKE',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: gameText(size: 8, color: GameColors.muted),
                ),
                Text(
                  '${state.ammo} / ${state.tactical ? state.reserveAmmo : state.weapon.magazine}',
                  style: gameText(
                    size: 22,
                    weight: FontWeight.w800,
                    color: state.ammo < 6 ? GameColors.accent : GameColors.ink,
                  ),
                ),
                if (state.reloading)
                  SizedBox(
                    width: 100,
                    height: 3,
                    child: FractionallySizedBox(
                      alignment: Alignment.centerLeft,
                      widthFactor: state.reloadProgress.clamp(0, 1),
                      child: const ColoredBox(color: GameColors.teal),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    ],
  );
}

class _Crosshair extends CustomPainter {
  _Crosshair(this.hit, {this.spread = 0, this.headshot = false});
  final bool hit, headshot;
  final double spread;
  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final paint = Paint()
      ..color = hit
          ? (headshot ? const Color(0xffffd352) : GameColors.accent)
          : const Color(0xffe3eadb)
      ..strokeWidth = hit ? (headshot ? 1.8 : 1.4) : 1.3;
    if (hit) {
      final inner = headshot ? 4.5 : 4.0;
      final outer = headshot ? 10.5 : 9.0;
      for (final x in [-1.0, 1.0]) {
        for (final y in [-1.0, 1.0]) {
          canvas.drawLine(
            center + Offset(x * inner, y * inner),
            center + Offset(x * outer, y * outer),
            paint,
          );
        }
      }
    } else {
      canvas.drawCircle(center, 1.2, paint);
      final gap = (5.0 + spread * 5.5).clamp(4.5, size.width * 0.38);
      final length = (gap + 6.5).clamp(gap + 2, size.width / 2);
      for (final axis in [const Offset(1, 0), const Offset(0, 1)]) {
        canvas.drawLine(center + axis * gap, center + axis * length, paint);
        canvas.drawLine(center - axis * gap, center - axis * length, paint);
      }
    }
  }

  @override
  bool shouldRepaint(_Crosshair oldDelegate) =>
      oldDelegate.hit != hit ||
      oldDelegate.headshot != headshot ||
      (oldDelegate.spread - spread).abs() > 0.02;
}
