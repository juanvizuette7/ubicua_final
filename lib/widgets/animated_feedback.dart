import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// Simple horizontal shake used to emphasize validation feedback.
class ShakeTransition extends StatelessWidget {
  const ShakeTransition({
    super.key,
    required this.animation,
    required this.child,
    this.magnitude = 12,
  });

  final Animation<double> animation;
  final Widget child;
  final double magnitude;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      builder: (context, child) {
        final dx = math.sin(animation.value * math.pi * 2) * magnitude;
        return Transform.translate(
          offset: Offset(dx, 0),
          child: child,
        );
      },
      child: child,
    );
  }
}
