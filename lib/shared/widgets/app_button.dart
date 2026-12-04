import 'package:material_ui/material_ui.dart';
import 'package:mafqud/core/theme/app_dimens.dart';
import 'package:mafqud/core/theme/theme_extensions.dart';

enum AppButtonVariant { primary, outline, ghost, danger }

/// A fully-functional button: tactile press-scale feedback, an actual
/// loading spinner that disables re-taps, optional icon, and 4 visual
/// variants — all driven by [context.tokens] so it repaints correctly
/// in dark mode.
class AppButton extends StatefulWidget {
  const AppButton({
    required this.label,
    required this.onPressed,
    this.variant = AppButtonVariant.primary,
    this.icon,
    this.isLoading = false,
    this.expand = true,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final AppButtonVariant variant;
  final IconData? icon;
  final bool isLoading;
  final bool expand;

  @override
  State<AppButton> createState() => _AppButtonState();
}

class _AppButtonState extends State<AppButton> {
  bool _pressed = false;

  bool get _enabled => widget.onPressed != null && !widget.isLoading;

  @override
  void didUpdateWidget(covariant AppButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if ((widget.isLoading || !_enabled) && _pressed) {
      _pressed = false;
    }
  }

  void _setPressed(bool value) {
    if (!_enabled) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;

    final Color? background;
    final Color foreground;
    final Border? border;

    switch (widget.variant) {
      case AppButtonVariant.primary:
        background = t.brandPrimary;
        foreground = t.textOnBrand;
        border = null;
      case AppButtonVariant.outline:
        background = null;
        foreground = t.brandPrimary;
        border = Border.all(color: t.brandPrimary, width: 1.4);
      case AppButtonVariant.ghost:
        background = t.surfaceElevated;
        foreground = t.textPrimary;
        border = null;
      case AppButtonVariant.danger:
        background = t.danger;
        foreground = t.textOnBrand;
        border = null;
    }

    final content = Row(
      mainAxisSize: widget.expand ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (widget.isLoading) ...[
          SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(
              strokeWidth: 2.2,
              color: foreground,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
        ] else if (widget.icon != null) ...[
          Icon(widget.icon, size: 19, color: foreground),
          const SizedBox(width: AppSpacing.sm),
        ],
        Flexible(
          child: Text(
            widget.label,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 15,
              color: foreground,
            ),
          ),
        ),
      ],
    );

    return Semantics(
      button: true,
      enabled: _enabled,
      label: widget.label,
      excludeSemantics: true,
      child: GestureDetector(
        onTapDown: (_) => _setPressed(true),
        onTapCancel: () => _setPressed(false),
        onTapUp: (_) => _setPressed(false),
        onTap: _enabled ? widget.onPressed : null,
        child: AnimatedScale(
          scale: _pressed ? 0.97 : 1.0,
          duration: AppMotion.fast,
          curve: Curves.easeOut,
          child: AnimatedOpacity(
            duration: AppMotion.fast,
            opacity: _enabled || widget.isLoading ? 1.0 : 0.5,
            child: Container(
              width: widget.expand ? double.infinity : null,
              padding: const EdgeInsets.symmetric(
                vertical: AppSpacing.lg,
                horizontal: AppSpacing.xl,
              ),
              decoration: BoxDecoration(
                color: background,
                borderRadius: BorderRadius.circular(AppRadius.lg),
                border: border,
                boxShadow: widget.variant == AppButtonVariant.primary
                    ? [
                        BoxShadow(
                          color: t.brandPrimary.withValues(alpha: 0.28),
                          blurRadius: 18,
                          offset: const Offset(0, 8),
                        ),
                      ]
                    : null,
              ),
              child: content,
            ),
          ),
        ),
      ),
    );
  }
}
