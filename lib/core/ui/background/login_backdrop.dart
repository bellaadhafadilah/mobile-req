import 'package:flutter/material.dart';

import '../tokens/liquid_glass_tokens.dart';
import 'aurora_background.dart';

class LoginBackdrop extends StatelessWidget {
  const LoginBackdrop({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = LiquidGlassTokens.primaryAccent(context);
    final strongOpacity = isDark ? 0.19 : 0.10;
    final softOpacity = isDark ? 0.10 : 0.055;

    return AuroraBackground(
      child: Stack(
        fit: StackFit.expand,
        children: [
          IgnorePointer(
            child: Stack(
              fit: StackFit.expand,
              children: [
                Positioned(
                  top: -150,
                  right: -120,
                  child: _GlowOrb(
                    size: 390,
                    color: accent,
                    opacity: strongOpacity,
                  ),
                ),
                Positioned(
                  left: -150,
                  bottom: -180,
                  child: _GlowOrb(
                    size: 420,
                    color: accent,
                    opacity: softOpacity,
                  ),
                ),
                Positioned(
                  right: -70,
                  bottom: 100,
                  child: _GlowOrb(
                    size: 200,
                    color: LiquidGlassTokens.primaryBlue,
                    opacity: softOpacity * 0.7,
                  ),
                ),
              ],
            ),
          ),
          child,
        ],
      ),
    );
  }
}

class _GlowOrb extends StatelessWidget {
  const _GlowOrb({
    required this.size,
    required this.color,
    required this.opacity,
  });

  final double size;
  final Color color;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [
              color.withValues(alpha: opacity),
              color.withValues(alpha: opacity * 0.28),
              color.withValues(alpha: 0),
            ],
            stops: const [0, 0.58, 1],
          ),
        ),
      ),
    );
  }
}
