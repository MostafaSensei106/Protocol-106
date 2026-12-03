import 'package:flutter/widgets.dart';

/// A quiet range silhouette keeps the launcher legible on small screens.
class RangeBackdrop extends StatelessWidget {
  const RangeBackdrop({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topRight,
        end: Alignment.bottomLeft,
        colors: [Color(0xff31464a), Color(0xff15232a), Color(0xff0b141b)],
      ),
    ),
    child: CustomPaint(painter: _RangePainter(), child: child),
  );
}

class _RangePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final horizon = Offset(size.width * .73, size.height * .40);
    final grid = Paint()
      ..color = const Color(0x143ec5b1)
      ..strokeWidth = 1;
    for (var i = -8; i <= 12; i++) {
      canvas.drawLine(horizon, Offset(i * size.width / 7, size.height), grid);
    }
    for (var i = 1; i <= 8; i++) {
      final t = i / 8;
      final y = horizon.dy + (size.height - horizon.dy) * t * t;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }
    final silhouette = Paint()..color = const Color(0x42101a20);
    for (var i = 0; i < 7; i++) {
      final x = size.width * (.45 + i * .09);
      final h = size.height * (i.isEven ? .14 : .22);
      canvas.drawRect(
        Rect.fromLTWH(x, horizon.dy - h, size.width * .065, h),
        silhouette,
      );
    }
    final ring = Paint()
      ..color = const Color(0x2077c8b4)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    canvas.drawCircle(horizon, 52, ring);
    canvas.drawCircle(horizon, 66, ring);
    canvas.drawLine(
      horizon - const Offset(82, 0),
      horizon + const Offset(82, 0),
      ring,
    );
    canvas.drawLine(
      horizon - const Offset(0, 82),
      horizon + const Offset(0, 82),
      ring,
    );
  }

  @override
  bool shouldRepaint(_RangePainter oldDelegate) => false;
}
