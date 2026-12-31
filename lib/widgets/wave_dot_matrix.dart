import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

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
    this.glowColor = const Color(0xFF8B5CF6),
    this.size = 286,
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
    _tAcc += dt * (widget.isPlaying ? 1.85 : 1.0);
    _rippleStrength *= 0.91;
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
            painter: _WaveMatrixPainter(
              t: _tAcc,
              isPlaying: widget.isPlaying,
              dotColor: widget.dotColor,
              glowColor: widget.glowColor,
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

class _WaveMatrixPainter extends CustomPainter {
  final double t;
  final bool isPlaying;
  final Color dotColor;
  final Color glowColor;
  final Offset? ripplePos;
  final double rippleStrength;

  _WaveMatrixPainter({
    required this.t,
    required this.isPlaying,
    required this.dotColor,
    required this.glowColor,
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
    final step = side / 39.0;
    final cx = size.width / 2;
    final cy = size.height / 2;

    // Focused ambient mood glow behind the halftone orb (matches Desktop v1.7.5+)
    final pulse = 0.92 + 0.08 * math.sin(t * 1.1);
    final glowRadius = side * 0.44 * pulse;
    final glowPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          glowColor.withValues(alpha: isPlaying ? 0.28 : 0.17),
          glowColor.withValues(alpha: isPlaying ? 0.10 : 0.05),
          Colors.transparent,
        ],
        stops: const [0.0, 0.55, 1.0],
      ).createShader(Rect.fromCircle(center: Offset(cx, cy), radius: glowRadius));
    canvas.drawCircle(Offset(cx, cy), glowRadius, glowPaint);

    final balls = List.generate(3, (i) {
      final a = (i * math.pi * 2) / 3 + t * 0.42;
      final orbit = 0.29 + 0.11 * math.sin(t * 0.83 + i * 2.1) + 0.06 * math.cos(t * 0.51 - i);
      final bx = orbit * math.cos(a) + 0.10 * math.sin(t * 0.66 + i * 1.7);
      final by = orbit * math.sin(a) + 0.08 * math.cos(t * 0.73 + i * 2);
      final r = 0.34 + 0.05 * math.sin(t * 0.91 + i * 2.4) + (isPlaying ? 0.03 : 0.0);
      final z = 0.5 + 0.5 * math.sin(t * 0.7 + i * 2.1);
      return [bx, by, r, z];
    });

    final rx = ripplePos != null ? (ripplePos!.dx / size.width) * 2 - 1 : 0.0;
    final ry = ripplePos != null ? (ripplePos!.dy / size.height) * 2 - 1 : 0.0;
    final dotPaint = Paint();

    for (int j = -19; j <= 19; j++) {
      for (int i = -19; i <= 19; i++) {
        final x = i / 19.0;
        final y = j / 19.0;
        double field = 0;
        double depth = 0;
        for (int b = 0; b < 3; b++) {
          final dx = x - balls[b][0];
          final dy = y - balls[b][1];
          final r = balls[b][2];
          final f = math.exp(-((dx * dx + dy * dy) / (r * r)) * 1.15);
          field += f;
          depth += f * balls[b][3];
        }
        if (rippleStrength > 0.02 && ripplePos != null) {
          final rd = math.sqrt((x - rx) * (x - rx) + (y - ry) * (y - ry));
          field += math.exp(-rd * rd * 10) * rippleStrength * 0.28;
        }
        final scale = _smooth(0.16, 0.38, field);
        if (scale < 0.02) continue;
        final shade = (1.0 - 0.16 * math.pow(depth / field, 2)).clamp(0.80, 1.0);
        final tinted = Color.lerp(glowColor, dotColor, 0.78) ?? dotColor;
        dotPaint.color = Color.lerp(Colors.black, tinted, shade) ?? dotColor;
        canvas.drawCircle(
          Offset(i * step + cx, j * step + cy),
          step * 0.45 * scale,
          dotPaint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _WaveMatrixPainter old) => true;
}
