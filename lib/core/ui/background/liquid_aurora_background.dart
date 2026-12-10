import 'package:flutter/material.dart';

import '../tokens/liquid_glass_tokens.dart';

/// Latar solid untuk menjaga tampilan tetap konsisten tanpa gradasi.
class LiquidAuroraBackground extends StatelessWidget {
  const LiquidAuroraBackground({
    super.key,
    required this.child,
    this.showAurora = true,
  });

  final Widget child;
  final bool showAurora;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final baseColor = isDark
        ? LiquidGlassTokens.backgroundDark
        : LiquidGlassTokens.backgroundLight;

    return SizedBox.expand(
      child: ColoredBox(color: baseColor, child: child),
    );
  }
}
