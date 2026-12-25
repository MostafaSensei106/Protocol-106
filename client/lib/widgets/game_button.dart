import 'package:flutter/widgets.dart';
import 'package:flutter/services.dart';

import '../core/audio/game_audio.dart';
import '../core/theme/game_tokens.dart';

abstract final class GameColors {
  static const background = GameTokens.carbon,
      panel = GameTokens.panel,
      muted = GameTokens.muted,
      ink = GameTokens.bone,
      accent = GameTokens.coral,
      teal = GameTokens.cyan,
      line = GameTokens.line;
}

TextStyle gameText({
  double size = 13,
  Color color = GameColors.ink,
  FontWeight weight = FontWeight.w500,
  double spacing = 0.5,
}) => TextStyle(
  fontSize: size,
  color: color,
  fontWeight: weight,
  fontFamily: size >= 20 ? GameTokens.displayFont : GameTokens.interfaceFont,
  fontFamilyFallback: GameTokens.fontFallback,
  letterSpacing: spacing,
  decoration: TextDecoration.none,
);

class GameButton extends StatefulWidget {
  const GameButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.primary = false,
    this.compact = false,
  });
  final String label;
  final VoidCallback onPressed;
  final bool primary, compact;
  @override
  State<GameButton> createState() => _GameButtonState();
}

class _GameButtonState extends State<GameButton> {
  bool _hover = false, _focused = false;
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: widget.label,
    child: FocusableActionDetector(
      shortcuts: const {
        SingleActivator(LogicalKeyboardKey.enter): ActivateIntent(),
        SingleActivator(LogicalKeyboardKey.space): ActivateIntent(),
      },
      actions: {
        ActivateIntent: CallbackAction<ActivateIntent>(
          onInvoke: (_) {
            widget.onPressed();
            return null;
          },
        ),
      },
      onShowFocusHighlight: (focused) => setState(() => _focused = focused),
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) {
          GameAudio.interface(SoundCue.uiHover);
          setState(() => _hover = true);
        },
        onExit: (_) => setState(() => _hover = false),
        child: GestureDetector(
          onTapDown: (_) => GameAudio.interface(SoundCue.uiClick),
          onTap: () {
            GameAudio.interface(SoundCue.uiRelease);
            widget.onPressed();
          },
          child: ClipPath(
            clipper: const TacticalCorner(),
            child: AnimatedContainer(
              duration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : GameTokens.transition,
              constraints: BoxConstraints(minHeight: widget.compact ? 44 : 56),
              padding: EdgeInsets.symmetric(
                horizontal: widget.compact ? 14 : 22,
                vertical: widget.compact ? 11 : 17,
              ),
              decoration: BoxDecoration(
                color: widget.primary
                    ? (_hover || _focused ? GameColors.ink : GameColors.accent)
                    : _hover || _focused
                    ? GameColors.line
                    : GameColors.panel,
                border: Border.all(
                  color: _focused
                      ? GameColors.teal
                      : widget.primary
                      ? GameColors.accent
                      : GameColors.line,
                  width: _focused ? 2 : 1,
                ),
              ),
              child: Text(
                widget.label,
                style: gameText(
                  size: widget.compact ? 12 : 16,
                  color: widget.primary
                      ? GameColors.background
                      : GameColors.ink,
                  weight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class TacticalCorner extends CustomClipper<Path> {
  const TacticalCorner({this.cut = 9});
  final double cut;
  @override
  Path getClip(Size size) => Path()
    ..moveTo(cut, 0)
    ..lineTo(size.width, 0)
    ..lineTo(size.width, size.height - cut)
    ..lineTo(size.width - cut, size.height)
    ..lineTo(0, size.height)
    ..lineTo(0, cut)
    ..close();
  @override
  bool shouldReclip(covariant TacticalCorner oldClipper) =>
      cut != oldClipper.cut;
}

class SettingBar extends StatelessWidget {
  const SettingBar({
    super.key,
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
    required this.display,
  });
  final String label, display;
  final double value, min, max;
  final ValueChanged<double> onChanged;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: gameText(size: 12, color: GameColors.muted),
            ),
          ),
          const SizedBox(width: 8),
          Text(display, style: gameText(size: 12)),
        ],
      ),
      const SizedBox(height: 10),
      LayoutBuilder(
        builder: (context, constraints) {
          void set(Offset p) => onChanged(
            (min + (p.dx / constraints.maxWidth).clamp(0, 1) * (max - min))
                .clamp(min, max),
          );
          return Semantics(
            label: label,
            value: display,
            increasedValue: 'Increase',
            decreasedValue: 'Decrease',
            onIncrease: () =>
                onChanged((value + (max - min) / 20).clamp(min, max)),
            onDecrease: () =>
                onChanged((value - (max - min) / 20).clamp(min, max)),
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapDown: (event) => set(event.localPosition),
              onHorizontalDragUpdate: (event) => set(event.localPosition),
              child: SizedBox(
                height: 24,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Stack(
                    children: [
                      Container(height: 3, color: GameColors.line),
                      FractionallySizedBox(
                        widthFactor: ((value - min) / (max - min)).clamp(0, 1),
                        child: Container(height: 3, color: GameColors.teal),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    ],
  );
}
