import 'package:flutter/material.dart';

class AnimatedEyeAvatar extends StatelessWidget {
  const AnimatedEyeAvatar({
    super.key,
    required this.openness,
    required this.glowColor,
    this.size = 120,
  });

  final double openness;
  final Color glowColor;
  final double size;

  @override
  Widget build(BuildContext context) {
    final double target = openness.clamp(0.0, 1.0);
    return Container(
      height: size,
      width: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [
            glowColor.withValues(alpha: 0.32),
            Colors.white.withValues(alpha: 0.05),
          ],
        ),
        border: Border.all(
          color: glowColor.withValues(alpha: 0.35),
          width: 1.3,
        ),
        boxShadow: [
          BoxShadow(
            color: glowColor.withValues(alpha: 0.25),
            blurRadius: 24,
            spreadRadius: 1,
          ),
        ],
      ),
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: target, end: target),
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeInOut,
        builder: (context, value, child) {
          final eyelid = (1 - value).clamp(0.0, 1.0);
          final irisScaleY = (0.15 + value * 0.85).clamp(0.12, 1.0);

          return ClipOval(
            child: Stack(
              alignment: Alignment.center,
              children: [
                Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Colors.deepPurple.shade900.withValues(alpha: 0.6),
                        Colors.deepPurple.shade700.withValues(alpha: 0.5),
                        Colors.deepPurple.shade400.withValues(alpha: 0.4),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                ),
                Transform.scale(
                  scaleY: irisScaleY,
                  child: Container(
                    width: size * 0.55,
                    height: size * 0.55,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          Colors.black.withValues(alpha: 0.88),
                          glowColor.withValues(alpha: 0.28),
                        ],
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: size * 0.22,
                  right: size * 0.27,
                  child: Container(
                    width: size * 0.14,
                    height: size * 0.14,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withValues(alpha: 0.18 + value * 0.3),
                    ),
                  ),
                ),
                if (eyelid > 0)
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    height: size * eyelid * 0.55 + size * 0.04,
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.deepPurple.shade900.withValues(alpha: 0.7),
                        borderRadius: const BorderRadius.vertical(
                          bottom: Radius.circular(24),
                        ),
                      ),
                    ),
                  ),
                if (eyelid > 0)
                  Positioned(
                    bottom: 0,
                    left: 0,
                    right: 0,
                    height: size * eyelid * 0.55 + size * 0.04,
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.deepPurple.shade900.withValues(alpha: 0.7),
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(24),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}
