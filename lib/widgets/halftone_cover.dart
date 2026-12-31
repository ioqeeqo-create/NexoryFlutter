import 'package:flutter/material.dart';
import 'nexory_cover.dart';

/// Crisp Dotify-style mix card cover with subtle fine halftone dot-matrix grain
/// (much cleaner than chunky drawn circles, keeping artwork sharp & luminous).
class HalftoneCover extends StatelessWidget {
  final String? url;
  final double size;
  final double radius;
  final bool halftone;

  const HalftoneCover({
    super.key,
    required this.url,
    this.size = 158,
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
            if (halftone) CustomPaint(painter: _DotifyScreenPainter()),
          ],
        ),
      ),
    );
  }
}

class _DotifyScreenPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = const Color(0x42000000);
    const step = 4.5;
    for (double y = 2.25; y < size.height; y += step) {
      for (double x = 2.25; x < size.width; x += step) {
        canvas.drawCircle(Offset(x, y), 1.05, p);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
