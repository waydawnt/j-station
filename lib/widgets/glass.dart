import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:j_station/providers/audio_provider.dart';
import 'package:j_station/services/tilt_service.dart';

/// Shared "liquid glass" styling: a living gradient backdrop, frosted blur on
/// the few floating surfaces (nav bar, mini player, player panel), a specular
/// highlight that follows the phone's tilt, and cheap translucent fills for
/// list items so scrolling stays smooth.

bool _isDark(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark;

/// Translucent fill for list items / inputs (no blur, so it is cheap).
Color glassFill(BuildContext context, {double strength = 1}) => _isDark(context)
    ? Colors.white.withValues(alpha: 0.08 * strength)
    : Colors.black.withValues(alpha: 0.05 * strength);

Color glassBorder(BuildContext context) => _isDark(context)
    ? Colors.white.withValues(alpha: 0.16)
    : Colors.black.withValues(alpha: 0.08);

/// Space lists need at the bottom so content can scroll above the floating
/// mini player and navigation bar.
double glassBottomInset(BuildContext context) =>
    160 + MediaQuery.paddingOf(context).bottom;

/// Full-screen gradient with slowly drifting colour glows. The main glow takes
/// its colour from the artwork of whatever is playing.
class GlassBackground extends ConsumerStatefulWidget {
  const GlassBackground({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<GlassBackground> createState() => _GlassBackgroundState();
}

class _GlassBackgroundState extends ConsumerState<GlassBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _drift = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 26),
  )..repeat();

  @override
  void dispose() {
    _drift.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dark = _isDark(context);
    final tint = ref.watch(nowPlayingColorProvider);
    final accent = tint ?? scheme.primary;
    final second = dark ? const Color(0xFF4F5BFF) : const Color(0xFFA9B4FF);

    return Stack(
      fit: StackFit.expand,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: dark
                  ? const [
                      Color(0xFF16080B),
                      Color(0xFF1F0E17),
                      Color(0xFF120B1C),
                    ]
                  : const [
                      Color(0xFFFFF3F1),
                      Color(0xFFFDE6E3),
                      Color(0xFFF3E9FA),
                    ],
            ),
          ),
        ),
        RepaintBoundary(
          child: TweenAnimationBuilder<Color?>(
            tween: ColorTween(end: accent),
            duration: const Duration(milliseconds: 1200),
            builder: (context, color, _) => AnimatedBuilder(
              animation: _drift,
              builder: (context, _) {
                final t = _drift.value * 2 * math.pi;
                return Stack(
                  children: [
                    Positioned(
                      top: -120 + 60 * math.sin(t),
                      left: -100 + 70 * math.cos(t),
                      child: _Glow(
                        color: color ?? accent,
                        size: 400,
                        alpha: dark ? 0.38 : 0.24,
                      ),
                    ),
                    Positioned(
                      bottom: 20 + 60 * math.cos(t * 0.8 + 1),
                      right: -140 + 60 * math.sin(t * 0.8 + 1),
                      child: _Glow(
                        color: second,
                        size: 440,
                        alpha: dark ? 0.30 : 0.25,
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
        // Sakura petals drifting down, behind everything.
        IgnorePointer(
          child: RepaintBoundary(
            child: AnimatedBuilder(
              animation: _drift,
              builder: (context, _) => CustomPaint(
                size: Size.infinite,
                painter: _PetalPainter(_drift.value, dark),
              ),
            ),
          ),
        ),
        widget.child,
      ],
    );
  }
}

class _PetalPainter extends CustomPainter {
  _PetalPainter(this.t, this.dark);

  final double t;
  final bool dark;

  static const _count = 9;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint();
    for (var i = 0; i < _count; i++) {
      final r = math.Random(i * 7919 + 13);
      final speed = 1 + (i % 3); // integer, so the loop is seamless
      final y = ((t * speed + r.nextDouble()) % 1) * (size.height + 60) - 30;
      final sway = math.sin((t * speed + r.nextDouble()) * 2 * math.pi) * 28;
      final x = r.nextDouble() * size.width + sway;
      final scale = 0.7 + r.nextDouble() * 0.9;
      paint.color = (dark ? const Color(0xFFFFB7D5) : const Color(0xFFFF8FB8))
          .withValues(alpha: dark ? 0.34 : 0.45);
      canvas
        ..save()
        ..translate(x, y)
        ..rotate(t * 2 * math.pi * speed + i)
        ..drawOval(
          Rect.fromCenter(
            center: Offset.zero,
            width: 13 * scale,
            height: 8 * scale,
          ),
          paint,
        )
        ..restore();
    }
  }

  @override
  bool shouldRepaint(covariant _PetalPainter old) =>
      old.t != t || old.dark != dark;
}

class _Glow extends StatelessWidget {
  const _Glow({required this.color, required this.size, required this.alpha});

  final Color color;
  final double size;
  final double alpha;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [
              color.withValues(alpha: alpha),
              color.withValues(alpha: 0),
            ],
          ),
        ),
      ),
    );
  }
}

/// A frosted-glass surface: blur + light gradient + bright rim + a specular
/// highlight that slides across it as the phone is tilted.
class GlassBox extends StatelessWidget {
  const GlassBox({
    super.key,
    required this.child,
    this.radius = 28,
    this.blur = 28,
    this.padding = EdgeInsets.zero,
  });

  final Widget child;
  final double radius;
  final double blur;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final dark = _isDark(context);
    final shape = BorderRadius.circular(radius);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: shape,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: dark ? 0.35 : 0.12),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: shape,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: shape,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: dark
                    ? [
                        Colors.white.withValues(alpha: 0.18),
                        Colors.white.withValues(alpha: 0.06),
                      ]
                    : [
                        Colors.white.withValues(alpha: 0.70),
                        Colors.white.withValues(alpha: 0.35),
                      ],
              ),
              border: Border.all(
                color: Colors.white.withValues(alpha: dark ? 0.25 : 0.8),
                width: 1,
              ),
            ),
            child: Stack(
              children: [
                Padding(padding: padding, child: child),
                Positioned.fill(
                  child: IgnorePointer(child: _Specular(dark: dark)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Soft diagonal sheen whose position follows the phone's tilt.
class _Specular extends StatelessWidget {
  const _Specular({required this.dark});

  final bool dark;

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: ValueListenableBuilder<Offset>(
        valueListenable: TiltService.tilt,
        builder: (context, tilt, _) {
          final peak = dark ? 0.26 : 0.55;
          return DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment(-1.6 + tilt.dx * 1.8, -1.2 + tilt.dy * 1.2),
                end: Alignment(1.0 + tilt.dx * 1.8, 1.2 + tilt.dy * 1.2),
                colors: [
                  Colors.white.withValues(alpha: 0),
                  Colors.white.withValues(alpha: peak),
                  Colors.white.withValues(alpha: 0),
                ],
                stops: const [0.30, 0.46, 0.62],
              ),
            ),
          );
        },
      ),
    );
  }
}

class GlassNavItem {
  const GlassNavItem(this.icon, this.selectedIcon, this.label);
  final IconData icon;
  final IconData selectedIcon;
  final String label;
}

/// Floating glass navigation bar with a spring-driven "lens" that stretches
/// as it slides between tabs and settles with a little bounce.
class GlassNavBar extends StatefulWidget {
  const GlassNavBar({
    super.key,
    required this.items,
    required this.selectedIndex,
    required this.onSelected,
  });

  final List<GlassNavItem> items;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  State<GlassNavBar> createState() => _GlassNavBarState();
}

class _GlassNavBarState extends State<GlassNavBar>
    with SingleTickerProviderStateMixin {
  static const _spring = SpringDescription(
    mass: 1,
    stiffness: 240,
    damping: 15,
  );

  late final AnimationController _pos = AnimationController.unbounded(
    vsync: this,
    value: widget.selectedIndex.toDouble(),
  );

  @override
  void didUpdateWidget(GlassNavBar old) {
    super.didUpdateWidget(old);
    if (old.selectedIndex != widget.selectedIndex) {
      _pos.animateWith(
        SpringSimulation(
          _spring,
          _pos.value,
          widget.selectedIndex.toDouble(),
          _pos.velocity,
        ),
      );
    }
  }

  @override
  void dispose() {
    _pos.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final n = widget.items.length;

    return GlassBox(
      radius: 32,
      blur: 30,
      padding: const EdgeInsets.all(6),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final itemW = constraints.maxWidth / n;
          return SizedBox(
            height: 56,
            child: Stack(
              children: [
                AnimatedBuilder(
                  animation: _pos,
                  builder: (context, _) {
                    // The lens stretches along its direction of travel and
                    // squashes slightly, like a drop of liquid in motion.
                    final stretch = (_pos.velocity.abs() * 0.12).clamp(
                      0.0,
                      0.7,
                    );
                    final w = itemW * (1 + stretch * 0.55);
                    final left = _pos.value * itemW - (w - itemW) / 2;
                    return Positioned(
                      left: left,
                      top: 0,
                      bottom: 0,
                      width: w,
                      child: Transform.scale(
                        scaleY: 1 - stretch * 0.10,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(26),
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                scheme.primary.withValues(alpha: 0.42),
                                scheme.primary.withValues(alpha: 0.22),
                              ],
                            ),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.35),
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: scheme.primary.withValues(alpha: 0.35),
                                blurRadius: 14,
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
                Row(
                  children: [
                    for (var i = 0; i < n; i++)
                      Expanded(
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () {
                            if (i != widget.selectedIndex) {
                              HapticFeedback.selectionClick();
                            }
                            widget.onSelected(i);
                          },
                          child: _NavItem(
                            item: widget.items[i],
                            selected: i == widget.selectedIndex,
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({required this.item, required this.selected});

  final GlassNavItem item;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = selected ? scheme.onSurface : scheme.onSurfaceVariant;
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        AnimatedScale(
          scale: selected ? 1.18 : 1.0,
          duration: const Duration(milliseconds: 380),
          curve: Curves.elasticOut,
          child: Icon(selected ? item.selectedIcon : item.icon, color: color),
        ),
        const SizedBox(height: 2),
        AnimatedDefaultTextStyle(
          duration: const Duration(milliseconds: 200),
          style: TextStyle(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: color,
          ),
          child: Text(item.label),
        ),
      ],
    );
  }
}
