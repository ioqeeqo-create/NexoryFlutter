import 'package:flutter/material.dart';

String? normalizeCoverUrl(String? raw, {int size = 500}) {
  if (raw == null) return null;
  var u = raw.trim();
  if (u.isEmpty) return null;
  u = u.replaceAll('%%', '${size}x$size');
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

  static const _headers = {
    'User-Agent': 'Mozilla/5.0 (iPhone; CPU iPhone OS 17_5 like Mac OS X) AppleWebKit/605.1.15',
  };

  @override
  Widget build(BuildContext context) {
    final normalized = normalizeCoverUrl(url);
    final child = (normalized != null)
        ? Image.network(
            normalized,
            width: width,
            height: height,
            fit: fit,
            headers: _headers,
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
    return Container(
      width: width,
      height: height,
      color: const Color(0xFF17171D),
      alignment: Alignment.center,
      child: Image.asset(
        'assets/images/nexory-icon.png',
        width: (width ?? 64) * 0.48,
        height: (height ?? 64) * 0.48,
      ),
    );
  }
}
