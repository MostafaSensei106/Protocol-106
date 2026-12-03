import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/settings/settings_cubit.dart';
import '../../../widgets/game_button.dart';
import '../game/training_state.dart';
import '../game/weapon_state.dart';

class TrainingHud extends StatelessWidget {
  const TrainingHud({super.key, required this.state, required this.onPause});
  final TrainingState state;
  final VoidCallback onPause;

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsCubit>().state;
    final hit = state.hitMarker > 0 && settings.hitMarkers;
    return SafeArea(
      child: Stack(
        children: [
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
                child: Padding(
                  padding: const EdgeInsets.all(8),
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
          Positioned(
            left: 20,
            bottom: 53,
            child: IgnorePointer(
              child: Text(
                'Q  FLASH ${state.flashCount}     E  SMOKE ${state.smokeCount}',
                style: gameText(size: 10),
              ),
            ),
          ),
          Positioned(
            left: 20,
            bottom: 16,
            child: IgnorePointer(
              child: Text(
                '+ 100',
                style: gameText(size: 24, weight: FontWeight.w700),
              ),
            ),
          ),
          Positioned(
            right: 20,
            bottom: 16,
            child: IgnorePointer(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(state.weapon.label, style: gameText(size: 10)),
                  const SizedBox(height: 4),
                  Text(
                    '${state.ammo.toString().padLeft(2, '0')} / ${state.weapon.magazine}',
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
          if (!state.aiming || hit)
            Center(
              child: IgnorePointer(
                child: CustomPaint(
                  size: Size.square(28 * settings.crosshairScale),
                  painter: _Crosshair(hit),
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
                    state.pickupPrompt,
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

class _Crosshair extends CustomPainter {
  _Crosshair(this.hit);
  final bool hit;
  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final paint = Paint()
      ..color = hit ? GameColors.accent : const Color(0xffe3eadb)
      ..strokeWidth = 1.3;
    if (hit) {
      for (final x in [-1.0, 1.0]) {
        for (final y in [-1.0, 1.0]) {
          canvas.drawLine(
            center + Offset(x * 4, y * 4),
            center + Offset(x * 9, y * 9),
            paint,
          );
        }
      }
    } else {
      canvas.drawCircle(center, 1.2, paint);
      final length = size.width / 2;
      for (final axis in [const Offset(1, 0), const Offset(0, 1)]) {
        canvas.drawLine(center + axis * 5, center + axis * length, paint);
        canvas.drawLine(center - axis * 5, center - axis * length, paint);
      }
    }
  }

  @override
  bool shouldRepaint(_Crosshair oldDelegate) => oldDelegate.hit != hit;
}
