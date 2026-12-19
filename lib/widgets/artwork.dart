import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

/// Rounded artwork with a themed fallback icon.
class Artwork extends StatelessWidget {
  const Artwork({
    super.key,
    required this.url,
    required this.size,
    this.radius = 12,
    this.fallbackIcon = Icons.radio,
    this.heroTag,
  });

  final String? url;
  final double size;
  final double radius;
  final IconData fallbackIcon;

  /// When set, the artwork flies between screens as a shared element.
  final Object? heroTag;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final fallback = Container(
      width: size,
      height: size,
      color: scheme.secondaryContainer,
      child: Icon(
        fallbackIcon,
        size: size * 0.5,
        color: scheme.onSecondaryContainer,
      ),
    );

    final image = ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: (url == null || url!.isEmpty)
          ? fallback
          : CachedNetworkImage(
              imageUrl: url!,
              width: size,
              height: size,
              fit: BoxFit.cover,
              memCacheWidth: (size * 2).round(),
              placeholder: (_, _) => fallback,
              errorWidget: (_, _, _) => fallback,
            ),
    );

    return heroTag == null ? image : Hero(tag: heroTag!, child: image);
  }
}
