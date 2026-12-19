import 'dart:ui';

import 'package:flutter/material.dart';

/// Shared "liquid glass" styling: soft gradient backdrop, frosted blur on the
/// few floating surfaces (nav bar, mini player, player panel) and cheap
/// translucent fills for list items so scrolling stays smooth.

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

/// Full-screen gradient with soft colour glows that the glass blurs against.
class GlassBackground extends StatelessWidget {
  const GlassBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dark = _isDark(context);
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
        Positioned(
          top: -120,
          left: -100,
          child: _Glow(
            color: scheme.primary,
            size: 380,
            alpha: dark ? 0.35 : 0.22,
          ),
        ),
        Positioned(
          bottom: 40,
          right: -140,
          child: _Glow(
            color: dark ? const Color(0xFF6B3FA0) : const Color(0xFFB98BE8),
            size: 420,
            alpha: dark ? 0.30 : 0.25,
          ),
        ),
        child,
      ],
    );
  }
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

/// A frosted-glass surface: blur + light gradient + bright rim.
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
            padding: padding,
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
            child: child,
          ),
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

/// Floating glass navigation bar.
class GlassNavBar extends StatelessWidget {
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
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return GlassBox(
      radius: 32,
      blur: 30,
      padding: const EdgeInsets.all(6),
      child: Row(
        children: [
          for (var i = 0; i < items.length; i++)
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onSelected(i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(26),
                    color: i == selectedIndex
                        ? scheme.primary.withValues(alpha: 0.28)
                        : Colors.transparent,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        i == selectedIndex
                            ? items[i].selectedIcon
                            : items[i].icon,
                        color: i == selectedIndex
                            ? scheme.primary
                            : scheme.onSurfaceVariant,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        items[i].label,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: i == selectedIndex
                              ? FontWeight.w700
                              : FontWeight.w500,
                          color: i == selectedIndex
                              ? scheme.primary
                              : scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
