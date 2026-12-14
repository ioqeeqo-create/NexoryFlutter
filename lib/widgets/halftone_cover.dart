import 'package:flutter/material.dart';
import 'nexory_cover.dart';

class HalftoneCover extends StatelessWidget {
  final String? url;
  final double size;
  final double radius;
  final bool halftone;

  const HalftoneCover({
    super.key,
    required this.url,
    this.size = 154,
    this.radius = 16,
    this.halftone = true,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: SizedBox(
        width: size,
        height: size,
        child: Stack(
          fit: StackFit.expand,
          children: [
            NexoryCover(url: url, width: size, height: size, fit: BoxFit.cover),
            if (halftone) CustomPaint(painter: _HalftoneOverlayPainter()),
          ],
        ),
      ),
    );
  }
}

class _HalftoneOverlayPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = const Color(0xA6000000);
    const step = 5.5;
    for (double y = 2.75; y < size.height; y += step) {
      for (double x = 2.75; x < size.width; x += step) {
        canvas.drawCircle(Offset(x, y), 1.65, p);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
