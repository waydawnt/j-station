import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';

import 'package:j_station/theme/city_pop.dart';

/// Shared "liquid glass" styling: a living gradient backdrop, frosted blur on
/// the few floating surfaces (nav bar, mini player, player panel), a specular
/// highlight that follows the phone's tilt, and cheap translucent fills for
/// list items so scrolling stays smooth.

bool _isDark(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark;

/// Translucent fill for list items / inputs (no blur, so it is cheap).
Color glassFill(BuildContext context, {double strength = 1}) => _isDark(context)
    ? Colors.white.withValues(alpha: 0.07 * strength)
    : Colors.white.withValues(alpha: 0.45 * strength);

Color glassBorder(BuildContext context) =>
    _isDark(context) ? CityPop.pinkSoft.withValues(alpha: 0.35) : CityPop.navy;

/// Space lists need at the bottom so content can scroll above the floating
/// mini player and navigation bar.
double glassBottomInset(BuildContext context) =>
    160 + MediaQuery.paddingOf(context).bottom;

/// Peach paper (navy night in dark mode) with a faint retro sun-stripe motif.
class GlassBackground extends StatelessWidget {
  const GlassBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Stack(
      fit: StackFit.expand,
      children: [
        ColoredBox(color: scheme.surface),
        IgnorePointer(
          child: RepaintBoundary(
            child: CustomPaint(
              size: Size.infinite,
              painter: _SunPainter(_isDark(context)),
            ),
          ),
        ),
        child,
      ],
    );
  }
}

class _SunPainter extends CustomPainter {
  _SunPainter(this.dark);
  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width * 0.92, size.height * 0.1);
    final r = size.width * 0.34;
    final paint = Paint()
      ..color = (dark ? CityPop.pink : CityPop.pink).withValues(
        alpha: dark ? 0.16 : 0.14,
      );
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    // Sun disc cut by horizontal stripes that grow towards the bottom.
    var y = c.dy - r;
    var gap = 2.0;
    while (y < c.dy + r) {
      final h = 9.0;
      final dy = (y + h / 2 - c.dy).abs();
      if (dy < r) {
        final half = math.sqrt(r * r - dy * dy);
        canvas.drawRect(
          Rect.fromLTRB(c.dx - half, y, c.dx + half, y + h),
          paint,
        );
      }
      y += h + gap;
      if (y > c.dy) gap += 1.2;
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _SunPainter old) => old.dark != dark;
}

/// A solid navy "cassette" surface used for the few floating elements (nav
/// bar, mini player, player panel): flat colour, bold outline, hard shadow.
class GlassBox extends StatelessWidget {
  const GlassBox({
    super.key,
    required this.child,
    this.radius = 28,
    this.blur = 0,
    this.padding = EdgeInsets.zero,
  });

  final Widget child;
  final double radius;
  final double blur;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final dark = _isDark(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: dark ? CityPop.navyLift : CityPop.navy,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(
          color: dark ? CityPop.pinkSoft.withValues(alpha: 0.5) : CityPop.navy,
          width: 2,
        ),
        boxShadow: [
          BoxShadow(
            color: (dark ? Colors.black : CityPop.pink).withValues(alpha: 0.35),
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: DefaultTextStyle.merge(
        style: const TextStyle(color: CityPop.peach),
        child: IconTheme(
          data: const IconThemeData(color: CityPop.peach),
          child: Padding(padding: padding, child: child),
        ),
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
                            color: scheme.secondary,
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
    final color = selected
        ? (Theme.of(context).brightness == Brightness.dark
              ? CityPop.navy
              : Colors.white)
        : CityPop.peach.withValues(alpha: 0.75);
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
            fontWeight: selected ? FontWeight.w900 : FontWeight.w700,
            color: color,
          ),
          child: Text(item.label),
        ),
      ],
    );
  }
}
