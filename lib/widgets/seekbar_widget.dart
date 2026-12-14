import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class SeekbarWidget extends StatefulWidget {
  final Duration position;
  final Duration duration;
  final String style; // 'classic' | 'thin' | 'smooth' | 'wavy' | 'shimmer' | 'wave' | 'live'
  final bool isPlaying;
  final ValueChanged<Duration> onSeek;

  const SeekbarWidget({
    super.key,
    required this.position,
    required this.duration,
    required this.style,
    required this.isPlaying,
    required this.onSeek,
  });

  @override
  State<SeekbarWidget> createState() => _SeekbarWidgetState();
}

class _SeekbarWidgetState extends State<SeekbarWidget> with SingleTickerProviderStateMixin {
  late final AnimationController _anim;
  double? _dragRatio;

  @override
  void initState() {
    super.initState();
    _anim = AnimationController(vsync: this, duration: const Duration(seconds: 2))..repeat();
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  double get _progress {
    if (_dragRatio != null) return _dragRatio!.clamp(0.0, 1.0);
    final total = widget.duration.inMilliseconds;
    if (total <= 0) return 0;
    return (widget.position.inMilliseconds / total).clamp(0.0, 1.0);
  }

  void _seekAt(double localX, double width) {
    if (width <= 0) return;
    final ratio = (localX / width).clamp(0.0, 1.0);
    setState(() => _dragRatio = ratio);
  }

  void _commitSeek() {
    if (_dragRatio == null) return;
    final ms = (widget.duration.inMilliseconds * _dragRatio!).round();
    HapticFeedback.selectionClick();
    widget.onSeek(Duration(milliseconds: ms));
    setState(() => _dragRatio = null);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onHorizontalDragStart: (d) => _seekAt(d.localPosition.dx, w),
          onHorizontalDragUpdate: (d) => _seekAt(d.localPosition.dx, w),
          onHorizontalDragEnd: (_) => _commitSeek(),
          onTapDown: (d) {
            _seekAt(d.localPosition.dx, w);
            _commitSeek();
          },
          child: SizedBox(
            height: 44,
            width: double.infinity,
            child: AnimatedBuilder(
              animation: _anim,
              builder: (_, __) {
                return CustomPaint(
                  painter: _SeekbarPainter(
                    progress: _progress,
                    style: widget.style,
                    phase: _anim.value * math.pi * 2,
                    isPlaying: widget.isPlaying,
                  ),
                );
              },
            ),
          ),
        );
      },
    );
  }
}

class _SeekbarPainter extends CustomPainter {
  final double progress;
  final String style;
  final double phase;
  final bool isPlaying;

  _SeekbarPainter({
    required this.progress,
    required this.style,
    required this.phase,
    required this.isPlaying,
  });

  static const List<double> _bars = [
    0.34, 0.56, 0.82, 0.44, 0.92, 0.65, 0.38, 0.72, 0.86, 0.48,
    0.61, 0.95, 0.52, 0.36, 0.78, 0.66, 0.88, 0.45, 0.59, 0.91,
    0.69, 0.41, 0.74, 0.84, 0.53, 0.62, 0.96, 0.49, 0.39, 0.80,
    0.64, 0.87, 0.46, 0.58, 0.90, 0.67, 0.42, 0.76, 0.85, 0.51,
    0.63, 0.79, 0.47, 0.35,
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final cy = size.height / 2;
    final activePaint = Paint()..color = Colors.white;
    final inactivePaint = Paint()..color = const Color(0x47FFFFFF);

    if (style == 'classic' || style == 'thin' || style == 'smooth' || style == 'shimmer') {
      final h = style == 'thin' ? 2.0 : (style == 'smooth' ? 8.0 : 4.5);
      final r = Radius.circular(h / 2);
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(0, cy - h / 2, size.width, h), r), inactivePaint);
      final fillW = size.width * progress;
      if (style == 'shimmer') {
        activePaint.shader = const LinearGradient(
          colors: [Color(0xFFFFFFFF), Color(0xFFFF8BB3), Color(0xFFFFFFFF)],
        ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
      }
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(0, cy - h / 2, fillW, h), r), activePaint);
      if (style == 'classic') {
        canvas.drawCircle(Offset(fillW, cy), 6.5, Paint()..color = Colors.white);
      }
      return;
    }

    if (style == 'wavy') {
      final activePath = Path();
      final inactivePath = Path();
      final splitX = size.width * progress;
      for (double x = 0; x <= size.width; x += 2) {
        final y = cy + math.sin(x * 0.14 + (isPlaying ? phase : 0)) * 5.0;
        if (x == 0) {
          activePath.moveTo(x, y);
          inactivePath.moveTo(x, y);
        } else {
          if (x <= splitX) {
            activePath.lineTo(x, y);
          } else {
            inactivePath.lineTo(x, y);
          }
        }
      }
      canvas.drawPath(
        inactivePath,
        Paint()
          ..color = const Color(0x47FFFFFF)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.0
          ..strokeCap = StrokeCap.round,
      );
      canvas.drawPath(
        activePath,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.2
          ..strokeCap = StrokeCap.round,
      );
      return;
    }

    // Default: 'wave' or 'live' (44 bars like Dotify)
    final count = _bars.length;
    final step = size.width / count;
    final barW = (step * 0.52).clamp(2.0, 3.6);
    for (int i = 0; i < count; i++) {
      var amp = _bars[i];
      if (style == 'live' && isPlaying) {
        amp = (amp * (0.65 + 0.35 * math.sin(phase * 2 + i * 0.65))).clamp(0.18, 1.0);
      }
      final h = (size.height * 0.72 * amp).clamp(4.0, size.height * 0.76);
      final x = i * step + (step - barW) / 2;
      final barRatio = (i + 0.5) / count;
      final paint = barRatio <= progress ? activePaint : inactivePaint;
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(x, cy - h / 2, barW, h), const Radius.circular(99)),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _SeekbarPainter old) => true;
}
