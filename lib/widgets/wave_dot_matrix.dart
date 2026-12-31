import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Authentic Dotify Mobile dense 52x52 organic dot-matrix metaball orb
/// (matches Screenshot #2: fine pinpoint outer falloff, wide sculpted lobes).
class WaveDotMatrix extends StatefulWidget {
  final bool isPlaying;
  final VoidCallback onTap;
  final VoidCallback onLongPress;
  final Color dotColor;
  final Color glowColor;
  final double size;

  const WaveDotMatrix({
    super.key,
    required this.isPlaying,
    required this.onTap,
    required this.onLongPress,
    this.dotColor = Colors.white,
    this.glowColor = Colors.white,
    this.size = 334,
  });

  @override
  State<WaveDotMatrix> createState() => _WaveDotMatrixState();
}

class _WaveDotMatrixState extends State<WaveDotMatrix> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  double _tAcc = 0;
  DateTime _lastTick = DateTime.now();
  Offset? _ripplePos;
  double _rippleStrength = 0;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(days: 1))
      ..addListener(_onTick)
      ..repeat();
  }

  void _onTick() {
    final now = DateTime.now();
    final dt = (now.difference(_lastTick).inMicroseconds / 1000000.0).clamp(0.0, 0.05);
    _lastTick = now;
    _tAcc += dt * (widget.isPlaying ? 1.45 : 0.68);
    _rippleStrength *= 0.90;
    if (_rippleStrength < 0.01) _rippleStrength = 0;
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (d) {
        HapticFeedback.lightImpact();
        setState(() {
          _ripplePos = d.localPosition;
          _rippleStrength = 1.0;
        });
      },
      onTap: widget.onTap,
      onLongPress: () {
        HapticFeedback.mediumImpact();
        widget.onLongPress();
      },
      child: AnimatedBuilder(
        animation: _ctrl,
        builder: (context, _) {
          return CustomPaint(
            painter: _DotifyMetaballPainter(
              t: _tAcc,
              isPlaying: widget.isPlaying,
              dotColor: widget.dotColor,
              ripplePos: _ripplePos,
              rippleStrength: _rippleStrength,
            ),
            size: Size(widget.size, widget.size),
          );
        },
      ),
    );
  }
}

class _DotifyMetaballPainter extends CustomPainter {
  final double t;
  final bool isPlaying;
  final Color dotColor;
  final Offset? ripplePos;
  final double rippleStrength;

  _DotifyMetaballPainter({
    required this.t,
    required this.isPlaying,
    required this.dotColor,
    required this.ripplePos,
    required this.rippleStrength,
  });

  double _smooth(double a, double b, double x) {
    final u = ((x - a) / (b - a)).clamp(0.0, 1.0);
    return u * u * (3 - 2 * u);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final side = math.min(size.width, size.height);
    const cols = 52;
    final step = side / cols;
    final ox = (size.width - side) / 2;
    final oy = (size.height - side) / 2;
    final half = side / 2;

    // 4 sculpted metaballs creating Dotify's wide organic 3-lobe / butterfly form
    final b1x = -0.34 + math.cos(t * 0.46) * 0.22;
    final b1y = 0.20 + math.sin(t * 0.38) * 0.22;
    final b2x = 0.36 + math.cos(t * 0.34 + 1.9) * 0.20;
    final b2y = 0.16 + math.sin(t * 0.42 + 0.8) * 0.24;
    final b3x = -0.02 + math.cos(t * 0.54 + 3.7) * 0.24;
    final b3y = -0.34 + math.sin(t * 0.32 + 2.5) * 0.20;
    final b4x = math.sin(t * 0.26 + 0.6) * 0.18;
    final b4y = -0.02 + math.cos(t * 0.40 + 2.0) * 0.18;

    final pulse = isPlaying ? (1.0 + 0.05 * math.sin(t * 3.0)) : 1.0;
    final paint = Paint()..style = PaintingStyle.fill;

    for (int gy = 0; gy < cols; gy++) {
      final py = oy + (gy + 0.5) * step;
      final ny = (py - (oy + half)) / half;
      for (int gx = 0; gx < cols; gx++) {
        final px = ox + (gx + 0.5) * step;
        final nx = (px - (ox + half)) / half;

        final radial2 = nx * nx + ny * ny;
        if (radial2 > 0.99) continue;

        final d1 = (nx - b1x) * (nx - b1x) + (ny - b1y) * (ny - b1y) + 0.020;
        final d2 = (nx - b2x) * (nx - b2x) + (ny - b2y) * (ny - b2y) + 0.020;
        final d3 = (nx - b3x) * (nx - b3x) + (ny - b3y) * (ny - b3y) + 0.022;
        final d4 = (nx - b4x) * (nx - b4x) + (ny - b4y) * (ny - b4y) + 0.024;

        var field = (0.104 / d1 + 0.100 / d2 + 0.088 / d3 + 0.054 / d4) * pulse;
        field *= _smooth(0.99, 0.70, radial2);

        if (ripplePos != null && rippleStrength > 0.01) {
          final rdx = (px - ripplePos!.dx) / half;
          final rdy = (py - ripplePos!.dy) / half;
          final rd = math.sqrt(rdx * rdx + rdy * rdy);
          field += rippleStrength * 0.42 * math.exp(-((rd - (1.0 - rippleStrength) * 0.9) * 5.0).abs());
        }

        // Smooth wide falloff from tiny pinpoint outer dots up to full crisp core dots
        final strength = _smooth(0.46, 1.62, field);
        if (strength <= 0.02) continue;

        final r = step * (0.06 + 0.36 * math.pow(strength, 0.92).toDouble());
        final alpha = (0.16 + 0.84 * strength).clamp(0.0, 1.0);
        paint.color = dotColor.withValues(alpha: alpha);
        canvas.drawCircle(Offset(px, py), r, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DotifyMetaballPainter old) => true;
}
