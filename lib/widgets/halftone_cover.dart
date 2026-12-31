import 'package:flutter/material.dart';
import 'nexory_cover.dart';

/// Authentic Dotify Mobile LED dot-matrix mix cover (matching vid_a 00:00–00:01):
/// Masks the artwork into a luminous black-backed dot-matrix grid where each dot reveals
/// the underlying cover color on pure pitch black!
class HalftoneCover extends StatelessWidget {
  final String? url;
  final double size;
  final double? width;
  final double? height;
  final double radius;
  final bool halftone;

  const HalftoneCover({
    super.key,
    required this.url,
    this.size = 158,
    this.width,
    this.height,
    this.radius = 16,
    this.halftone = true,
  });

  @override
  Widget build(BuildContext context) {
    final w = width ?? size;
    final h = height ?? size;
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: Container(
        width: w,
        height: h,
        color: Colors.black,
        child: halftone
            ? ClipPath(
                clipper: _DotMatrixClipper(cellSize: 6.8),
                child: ColorFiltered(
                  colorFilter: const ColorFilter.matrix(<double>[
                    1.18, 0, 0, 0, 8,
                    0, 1.18, 0, 0, 8,
                    0, 0, 1.18, 0, 8,
                    0, 0, 0, 1, 0,
                  ]),
                  child: NexoryCover(url: url, width: w, height: h, fit: BoxFit.cover),
                ),
              )
            : NexoryCover(url: url, width: w, height: h, fit: BoxFit.cover),
      ),
    );
  }
}

class _DotMatrixClipper extends CustomClipper<Path> {
  final double cellSize;
  const _DotMatrixClipper({required this.cellSize});

  @override
  Path getClip(Size size) {
    final path = Path();
    final r = cellSize * 0.39;
    final half = cellSize / 2;
    for (double y = half; y < size.height; y += cellSize) {
      for (double x = half; x < size.width; x += cellSize) {
        path.addOval(Rect.fromCircle(center: Offset(x, y), radius: r));
      }
    }
    return path;
  }

  @override
  bool shouldReclip(covariant _DotMatrixClipper oldClipper) => oldClipper.cellSize != cellSize;
}
