import 'package:flutter/material.dart' hide BoxDecoration, BoxShadow;
import 'package:flutter_inset_shadow/flutter_inset_shadow.dart';

class NeuBox extends StatelessWidget {
  const NeuBox({
    super.key,
    required this.isPressed,
    required this.child,
    this.radius = 8.0,
    this.pressedOffset = 3.0,
    this.unPressedOffset = 6.0,
  });

  final bool isPressed;
  final double radius;
  final Widget child;
  final double pressedOffset;
  final double unPressedOffset;

  @override
  Widget build(BuildContext context) {
    Offset distance = isPressed
        ? Offset(pressedOffset, pressedOffset)
        : Offset(unPressedOffset, unPressedOffset);
    double blur = isPressed ? 4 : 8;

    return Container(
      decoration: BoxDecoration(
        color: Colors.grey.shade300,
        borderRadius: BorderRadius.circular(radius),
        boxShadow: [
          BoxShadow(
            color: Colors.white,
            offset: -distance,
            blurRadius: blur,
            inset: isPressed,
          ),
          BoxShadow(
            color: Colors.grey.shade600,
            offset: distance,
            blurRadius: blur,
            inset: isPressed,
          ),
        ],
      ),
      child: child,
    );
  }
}
