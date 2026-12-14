import 'package:flutter/material.dart';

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
            if (url != null && url!.isNotEmpty)
              Image.network(
                url!,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => _fallback(),
              )
            else
              _fallback(),
            if (halftone) CustomPaint(painter: _HalftoneOverlayPainter()),
          ],
        ),
      ),
    );
  }

  Widget _fallback() {
    return Container(
      color: const Color(0xFF18181D),
      alignment: Alignment.center,
      child: Image.asset('assets/images/nexory-icon.png', width: size * 0.42, height: size * 0.42),
    );
  }
}

class _HalftoneOverlayPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = const Color(0x9E000000);
    const step = 5.0;
    for (double y = 2.5; y < size.height; y += step) {
      for (double x = 2.5; x < size.width; x += step) {
        canvas.drawCircle(Offset(x, y), 1.45, p);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
