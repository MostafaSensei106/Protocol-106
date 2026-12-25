import 'package:flutter/widgets.dart';

import 'game_button.dart';

/// Artwork stays decorative; navigation and text are native Flutter widgets.
class OperationBackdrop extends StatelessWidget {
  const OperationBackdrop({
    super.key,
    required this.child,
    this.facility = false,
    this.dim = false,
  });
  final Widget child;
  final bool facility, dim;
  @override
  Widget build(BuildContext context) => ColoredBox(
    color: GameColors.background,
    child: Stack(
      fit: StackFit.expand,
      children: [
        ExcludeSemantics(
          child: Image.asset(
            facility
                ? 'assets/ui/training_facility.png'
                : 'assets/ui/operation_dusk.png',
            fit: BoxFit.cover,
            alignment: const Alignment(.35, 0),
            cacheWidth: 1920,
            errorBuilder: (_, error, stack) => const SizedBox.expand(),
          ),
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: dim
                  ? const [Color(0xf50e1722), Color(0xda0e1722)]
                  : const [
                      Color(0xf00e1722),
                      Color(0x990e1722),
                      Color(0x160e1722),
                    ],
              stops: dim ? null : const [0, .44, 1],
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
            ),
          ),
        ),
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0x000e1722), Color(0xb00e1722)],
              begin: Alignment.center,
              end: Alignment.bottomCenter,
            ),
          ),
        ),
        child,
      ],
    ),
  );
}

class ProtocolBrand extends StatelessWidget {
  const ProtocolBrand({super.key});
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      ClipPath(
        clipper: const TacticalCorner(cut: 6),
        child: Container(
          width: 38,
          height: 38,
          color: GameColors.accent,
          alignment: Alignment.center,
          child: Text(
            'P',
            style: gameText(
              size: 30,
              weight: FontWeight.w700,
              color: GameColors.background,
            ),
          ),
        ),
      ),
      const SizedBox(width: 12),
      Text(
        'P / 106',
        style: gameText(size: 19, spacing: 3, weight: FontWeight.w700),
      ),
    ],
  );
}
