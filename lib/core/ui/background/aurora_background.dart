import 'package:flutter/material.dart';

import '../tokens/dashboard_v2_tokens.dart';

/// Latar belakang solid untuk Dashboard v2.
class AuroraBackground extends StatelessWidget {
  const AuroraBackground({
    super.key,
    required this.child,
    this.showOrbs = true,
  });

  final Widget child;
  final bool showOrbs;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final background = isDark
        ? DashboardV2Tokens.backgroundDark
        : DashboardV2Tokens.backgroundLight;
    return SizedBox.expand(
      child: ColoredBox(color: background, child: child),
    );
  }
}
