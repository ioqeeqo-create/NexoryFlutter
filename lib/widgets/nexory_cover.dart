import 'package:flutter/material.dart';

String? normalizeCoverUrl(String? raw, {int size = 300}) {
  if (raw == null) return null;
  var u = raw.trim();
  if (u.isEmpty) return null;
  u = u.replaceAll('%%', '${size}x$size');
  if (u.contains('avatars.yandex.net')) {
    u = u.replaceAll('/500x500', '/300x300');
  }
  if (u.startsWith('//')) {
    u = 'https:$u';
  } else if (!u.startsWith('http://') && !u.startsWith('https://')) {
    u = 'https://$u';
  }
  u = u.replaceFirst('http://', 'https://');
  return u;
}

class NexoryCover extends StatelessWidget {
  final String? url;
  final double? width;
  final double? height;
  final BoxFit fit;
  final BorderRadius? borderRadius;

  const NexoryCover({
    super.key,
    required this.url,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.borderRadius,
  });

  @override
  Widget build(BuildContext context) {
    final normalized = normalizeCoverUrl(url);
    final child = (normalized != null)
        ? Image.network(
            normalized,
            width: width,
            height: height,
            fit: fit,
            frameBuilder: (_, img, frame, wasSync) {
              if (wasSync) return img;
              return AnimatedOpacity(
                opacity: frame == null ? 0.0 : 1.0,
                duration: const Duration(milliseconds: 220),
                child: img,
              );
            },
            errorBuilder: (_, __, ___) => _fallback(),
          )
        : _fallback();

    if (borderRadius != null) {
      return ClipRRect(borderRadius: borderRadius!, child: child);
    }
    return child;
  }

  Widget _fallback() {
    final safeW = (width != null && width!.isFinite) ? width! : 64.0;
    final safeH = (height != null && height!.isFinite) ? height! : safeW;
    final iconSize = (safeW < safeH ? safeW : safeH) * 0.48;
    return Container(
      width: width,
      height: height,
      color: const Color(0xFF17171D),
      alignment: Alignment.center,
      child: Image.asset(
        'assets/images/nexory-icon.png',
        width: iconSize,
        height: iconSize,
      ),
    );
  }
}
