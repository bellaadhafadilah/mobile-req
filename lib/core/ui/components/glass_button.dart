import 'package:flutter/material.dart';

import '../motion/liquid_motion.dart';
import '../tokens/dashboard_v2_tokens.dart';
import '../tokens/liquid_glass_tokens.dart';

enum GlassButtonVariant { primary, secondary, glass, destructive, ghost }

/// Tombol Liquid Glass (v2) dengan warna hijau Kemenkes pada primary,
/// kapsul kaca putih pada varian glass, spring feedback, dan target tap >= 48dp.
class GlassButton extends StatefulWidget {
  const GlassButton({
    super.key,
    required this.onPressed,
    required this.label,
    this.icon,
    this.variant = GlassButtonVariant.primary,
    this.isLoading = false,
    this.width,
    this.height = 48.0, // Minimal 48dp untuk aksesibilitas WCAG
    this.borderRadius,
  });

  final VoidCallback? onPressed;
  final String label;
  final IconData? icon;
  final GlassButtonVariant variant;
  final bool isLoading;
  final double? width;
  final double height;
  final BorderRadius? borderRadius;

  @override
  State<GlassButton> createState() => _GlassButtonState();
}

class _GlassButtonState extends State<GlassButton> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bool highContrast =
        MediaQuery.maybeOf(context)?.highContrast ?? false;
    final effectiveRadius =
        widget.borderRadius ?? const BorderRadius.all(Radius.circular(16));
    final bool isInteractive = !widget.isLoading && widget.onPressed != null;

    final Color? solidBg;
    final Color fg;
    final Border? border;
    final List<BoxShadow>? shadows;

    switch (widget.variant) {
      case GlassButtonVariant.primary:
        solidBg = LiquidGlassTokens.primaryButtonFill(context);
        fg = Colors.white;
        border = Border.all(
          color: Colors.white.withValues(alpha: highContrast ? 0.9 : 0.45),
          width: highContrast ? 1.5 : 1.0,
        );
        shadows = const [
          BoxShadow(
            color: Color.fromRGBO(0, 78, 40, 0.22),
            blurRadius: 18,
            offset: Offset(0, 8),
          ),
        ];
      case GlassButtonVariant.secondary:
        solidBg = isDark
            ? LiquidGlassTokens.surfaceSolidDark
            : const Color(0xFFF1F5F9);
        fg = DashboardV2Tokens.primaryText(context);
        border = Border.all(
          color: (isDark ? Colors.white : DashboardV2Tokens.textPrimary)
              .withValues(alpha: 0.14),
          width: 1.0,
        );
        shadows = null;
      case GlassButtonVariant.glass:
        solidBg = isDark
            ? LiquidGlassTokens.surfaceSolidDark.withValues(alpha: 0.82)
            : Colors.white.withValues(alpha: 0.82);
        fg = DashboardV2Tokens.primaryIcon(context);
        border = Border.all(
          color: highContrast
              ? (isDark ? Colors.white : DashboardV2Tokens.textPrimary)
              : (isDark ? Colors.white.withValues(alpha: 0.28) : Colors.white),
          width: highContrast ? 1.5 : 1.0,
        );
        shadows = const [
          BoxShadow(
            color: Color.fromRGBO(0, 78, 40, 0.12),
            blurRadius: 14,
            offset: Offset(0, 6),
          ),
        ];
      case GlassButtonVariant.destructive:
        solidBg = LiquidGlassTokens.accentRed;
        fg = Colors.white;
        border = Border.all(
          color: Colors.white.withValues(alpha: 0.35),
          width: 1.0,
        );
        shadows = const [
          BoxShadow(
            color: Color.fromRGBO(220, 38, 38, 0.22),
            blurRadius: 14,
            offset: Offset(0, 6),
          ),
        ];
      case GlassButtonVariant.ghost:
        solidBg = Colors.transparent;
        fg = DashboardV2Tokens.primaryIcon(context);
        border = null;
        shadows = null;
    }

    final content = Row(
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.isLoading) ...[
          SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(
              strokeWidth: 2.2,
              valueColor: AlwaysStoppedAnimation<Color>(fg),
            ),
          ),
          const SizedBox(width: 10),
        ] else if (widget.icon != null) ...[
          Icon(widget.icon, size: 18, color: fg),
          const SizedBox(width: 8),
        ],
        Flexible(
          child: Text(
            widget.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: fg,
              fontSize: 15,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.2,
            ),
          ),
        ),
      ],
    );

    final double minH = widget.height < 48.0 ? 48.0 : widget.height;

    return Semantics(
      button: true,
      enabled: isInteractive,
      label: widget.label,
      child: AnimatedScale(
        duration: LiquidMotion.duration(
          context,
          LiquidGlassTokens.durationFast,
        ),
        curve: _isPressed
            ? LiquidGlassTokens.springCurve
            : LiquidGlassTokens.springBounceCurve,
        scale: _isPressed && isInteractive ? 0.965 : 1.0,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minWidth: widget.width ?? 48.0,
            minHeight: minH,
          ),
          child: Container(
            width: widget.width,
            height: minH,
            decoration: BoxDecoration(
              color: solidBg,
              borderRadius: effectiveRadius,
              boxShadow: shadows,
            ),
            child: DecoratedBox(
              position: DecorationPosition.foreground,
              decoration: BoxDecoration(
                borderRadius: effectiveRadius,
                border: border,
              ),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: effectiveRadius,
                  splashColor: widget.variant == GlassButtonVariant.primary
                      ? Colors.white.withValues(alpha: 0.16)
                      : null,
                  onTapDown: isInteractive
                      ? (_) => setState(() => _isPressed = true)
                      : null,
                  onTapUp: isInteractive
                      ? (_) => setState(() => _isPressed = false)
                      : null,
                  onTapCancel: isInteractive
                      ? () => setState(() => _isPressed = false)
                      : null,
                  onTap: !isInteractive
                      ? null
                      : () {
                          LiquidHaptics.tap();
                          widget.onPressed!();
                        },
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: content,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
