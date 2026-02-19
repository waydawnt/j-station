import 'package:flutter/material.dart';

class NeuText extends StatelessWidget {
  const NeuText({
    super.key,
    required this.text,
    required this.textSize,
    required this.baseColor,
    this.offsetValue = 2,
    this.radius = 8,
    this.isBold = false,
  });

  final String text;
  final double textSize;
  final Color baseColor;
  final double offsetValue;
  final double radius;
  final bool isBold;

  @override
  Widget build(BuildContext context) {
    final darkShadow = Colors.grey.shade600;
    final lightShadow = Colors.white;

    return Text(
      text,
      style: TextStyle(
        fontSize: textSize,
        fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
        color: baseColor,
        shadows: [
          Shadow(
            color: lightShadow,
            offset: Offset(-offsetValue, -offsetValue),
            blurRadius: radius,
          ),
          Shadow(
            color: darkShadow,
            offset: Offset(offsetValue, offsetValue),
            blurRadius: radius,
          ),
        ],
      ),
    );
  }
}
