import 'dart:math' as math;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import 'package:j_station/models/radio_station.dart';
import 'package:j_station/theme/station_palette.dart';

/// Original, generated anime-style cover for a station: a gradient sky with a
/// sun or moon, layered mountains, sometimes a torii gate, falling petals and
/// a big kanji watermark. The station's own logo (if it has one) becomes a
/// small badge in the corner.
class StationArt extends StatelessWidget {
  const StationArt({
    super.key,
    required this.station,
    required this.size,
    this.radius = 16,
    this.heroTag,
  });

  final RadioStation station;
  final double size;
  final double radius;
  final Object? heroTag;

  @override
  Widget build(BuildContext context) {
    final logo = station.favicon;
    final showBadge = logo != null && logo.isNotEmpty && size >= 44;

    final art = RepaintBoundary(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: SizedBox(
          width: size,
          height: size,
          child: Stack(
            fit: StackFit.expand,
            children: [
              CustomPaint(painter: _CoverPainter(paletteFor(station))),
              if (showBadge)
                Positioned(
                  right: size * 0.06,
                  bottom: size * 0.06,
                  width: size * 0.32,
                  height: size * 0.32,
                  child: CachedNetworkImage(
                    imageUrl: logo,
                    memCacheWidth: 96,
                    placeholder: (_, _) => const SizedBox.shrink(),
                    errorWidget: (_, _, _) => const SizedBox.shrink(),
                    imageBuilder: (context, provider) => DecoratedBox(
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.92),
                        borderRadius: BorderRadius.circular(size * 0.08),
                        border: Border.all(color: Colors.white, width: 1),
                      ),
                      child: Padding(
                        padding: EdgeInsets.all(size * 0.02),
                        child: Image(image: provider, fit: BoxFit.contain),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
    return heroTag == null ? art : Hero(tag: heroTag!, child: art);
  }
}

class _CoverPainter extends CustomPainter {
  _CoverPainter(this.p);

  final StationPalette p;

  @override
  void paint(Canvas canvas, Size size) {
    final rnd = math.Random(p.seed);
    final w = size.width;
    final h = size.height;
    final rect = Offset.zero & size;

    // Sky.
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [p.top, p.bottom],
        ).createShader(rect),
    );

    // Stars on night scenes.
    if (p.night) {
      final star = Paint()..color = Colors.white;
      for (var i = 0; i < 16; i++) {
        star.color = Colors.white.withValues(
          alpha: 0.35 + 0.5 * rnd.nextDouble(),
        );
        canvas.drawCircle(
          Offset(rnd.nextDouble() * w, rnd.nextDouble() * h * 0.55),
          w * (0.004 + 0.008 * rnd.nextDouble()),
          star,
        );
      }
    }

    // Sun / moon with a soft glow.
    final sunC = Offset(
      w * (0.26 + 0.48 * rnd.nextDouble()),
      h * (0.28 + 0.14 * rnd.nextDouble()),
    );
    final sunR = w * (0.14 + 0.07 * rnd.nextDouble());
    final sunColor = p.night
        ? const Color(0xFFFFF4D6)
        : const Color(0xFFFFF1E8);
    canvas.drawCircle(
      sunC,
      sunR * 2.4,
      Paint()
        ..shader = RadialGradient(
          colors: [
            p.accent.withValues(alpha: 0.55),
            p.accent.withValues(alpha: 0),
          ],
        ).createShader(Rect.fromCircle(center: sunC, radius: sunR * 2.4)),
    );
    canvas.drawCircle(
      sunC,
      sunR,
      Paint()..color = sunColor.withValues(alpha: 0.95),
    );

    // Thin clouds.
    final cloud = Paint()..color = Colors.white.withValues(alpha: 0.14);
    for (var i = 0; i < 3; i++) {
      final y = h * (0.2 + 0.2 * rnd.nextDouble());
      final x = w * (rnd.nextDouble() * 0.6);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x, y, w * (0.25 + 0.25 * rnd.nextDouble()), h * 0.018),
          Radius.circular(h),
        ),
        cloud,
      );
    }

    // Mountain layers, back (light) to front (dark).
    final dark = Color.lerp(p.top, const Color(0xFF0B0820), 0.7)!;
    for (var layer = 0; layer < 3; layer++) {
      final base = h * (0.60 + 0.09 * layer);
      final amp = h * (0.12 - 0.02 * layer);
      final f1 = 2.0 + rnd.nextDouble() * 2.5;
      final f2 = 5.0 + rnd.nextDouble() * 4.0;
      final ph1 = rnd.nextDouble() * 6.28;
      final ph2 = rnd.nextDouble() * 6.28;
      final path = Path()..moveTo(0, h);
      for (var x = 0.0; x <= w; x += w / 40) {
        final t = x / w;
        final y =
            base -
            amp * (0.5 + 0.5 * math.sin(t * f1 * math.pi + ph1)) -
            amp * 0.35 * math.sin(t * f2 * math.pi + ph2);
        path.lineTo(x, y);
      }
      path
        ..lineTo(w, h)
        ..close();
      canvas.drawPath(
        path,
        Paint()
          ..color = Color.lerp(
            p.bottom,
            dark,
            0.35 + 0.28 * layer,
          )!.withValues(alpha: 0.92),
      );

      // A torii gate on the middle ridge for some stations.
      final wantsTorii =
          p.mood == StationMood.news ||
          p.mood == StationMood.classical ||
          p.seed % 3 == 0;
      if (layer == 1 && wantsTorii) {
        final tx = w * (0.58 + 0.2 * rnd.nextDouble());
        final tw = w * 0.17;
        final top = base - amp * 0.9;
        final torii = Paint()..color = dark.withValues(alpha: 0.95);
        final pillar = tw * 0.09;
        canvas.drawRect(Rect.fromLTWH(tx, top, pillar, tw * 0.95), torii);
        canvas.drawRect(
          Rect.fromLTWH(tx + tw - pillar, top, pillar, tw * 0.95),
          torii,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(tx - tw * 0.12, top - tw * 0.02, tw * 1.24, tw * 0.1),
            Radius.circular(tw * 0.05),
          ),
          torii,
        );
        canvas.drawRect(
          Rect.fromLTWH(tx + tw * 0.05, top + tw * 0.2, tw * 0.9, tw * 0.07),
          torii,
        );
      }
    }

    // Sakura petals on soft scenes.
    final petals =
        p.mood == StationMood.pop ||
        p.mood == StationMood.classical ||
        p.mood == StationMood.anime ||
        rnd.nextDouble() < 0.3;
    if (petals) {
      final petalPaint = Paint()
        ..color = const Color(0xFFFFD6E8).withValues(alpha: 0.85);
      for (var i = 0; i < 9; i++) {
        canvas
          ..save()
          ..translate(rnd.nextDouble() * w, rnd.nextDouble() * h * 0.8)
          ..rotate(rnd.nextDouble() * 6.28)
          ..drawOval(
            Rect.fromCenter(
              center: Offset.zero,
              width: w * (0.035 + 0.025 * rnd.nextDouble()),
              height: w * 0.02,
            ),
            petalPaint,
          )
          ..restore();
      }
    }

    // Kanji watermark.
    final tp = TextPainter(
      text: TextSpan(
        text: p.kanji,
        style: TextStyle(
          fontSize: h * 0.62,
          height: 1,
          fontWeight: FontWeight.w900,
          color: Colors.white.withValues(alpha: 0.17),
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(w - tp.width * 0.82, -h * 0.06));
  }

  @override
  bool shouldRepaint(covariant _CoverPainter old) => old.p.seed != p.seed;
}
