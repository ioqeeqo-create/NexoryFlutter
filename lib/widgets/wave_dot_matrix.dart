import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Authentic Dotify Mobile organic 2-lobe / 3-lobe morphing dot-matrix metaball orb
/// (exact wide butterfly/heart spread & crisp dot sizing matching vid_a 00:00).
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
    this.size = 316,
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
    const cols = 42;
    final step = side / cols;
    final ox = (size.width - side) / 2;
    final oy = (size.height - side) / 2;
    final half = side / 2;

    // Wider organic spread so the silhouette creates Dotify's iconic sculpted 2-3 lobe shape
    final b1x = -0.30 + math.cos(t * 0.48) * 0.24;
    final b1y = 0.04 + math.sin(t * 0.39) * 0.26;
    final b2x = 0.32 + math.cos(t * 0.35 + 1.8) * 0.22;
    final b2y = -0.18 + math.sin(t * 0.44 + 0.9) * 0.28;
    final b3x = 0.06 + math.cos(t * 0.57 + 3.9) * 0.28;
    final b3y = 0.28 + math.sin(t * 0.33 + 2.7) * 0.22;
    final b4x = math.sin(t * 0.27 + 0.6) * 0.22;
    final b4y = -0.06 + math.cos(t * 0.42 + 2.1) * 0.22;

    final pulse = isPlaying ? (1.0 + 0.055 * math.sin(t * 3.0)) : 1.0;
    final paint = Paint()..style = PaintingStyle.fill;

    for (int gy = 0; gy < cols; gy++) {
      final py = oy + (gy + 0.5) * step;
      final ny = (py - (oy + half)) / half;
      for (int gx = 0; gx < cols; gx++) {
        final px = ox + (gx + 0.5) * step;
        final nx = (px - (ox + half)) / half;

        final radial2 = nx * nx + ny * ny;
        if (radial2 > 0.99) continue;

        final d1 = (nx - b1x) * (nx - b1x) + (ny - b1y) * (ny - b1y) + 0.018;
        final d2 = (nx - b2x) * (nx - b2x) + (ny - b2y) * (ny - b2y) + 0.018;
        final d3 = (nx - b3x) * (nx - b3x) + (ny - b3y) * (ny - b3y) + 0.020;
        final d4 = (nx - b4x) * (nx - b4x) + (ny - b4y) * (ny - b4y) + 0.022;

        var field = (0.102 / d1 + 0.098 / d2 + 0.072 / d3 + 0.058 / d4) * pulse;
        field *= _smooth(0.99, 0.74, radial2);

        if (ripplePos != null && rippleStrength > 0.01) {
          final rdx = (px - ripplePos!.dx) / half;
          final rdy = (py - ripplePos!.dy) / half;
          final rd = math.sqrt(rdx * rdx + rdy * rdy);
          field += rippleStrength * 0.44 * math.exp(-((rd - (1.0 - rippleStrength) * 0.9) * 5.0).abs());
        }

        final strength = _smooth(0.66, 1.72, field);
        if (strength <= 0.03) continue;

        final r = step * (0.09 + 0.34 * strength);
        final alpha = (0.24 + 0.76 * strength).clamp(0.0, 1.0);
        paint.color = dotColor.withValues(alpha: alpha);
        canvas.drawCircle(Offset(px, py), r, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DotifyMetaballPainter old) => true;
}
