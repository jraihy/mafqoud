import 'package:material_ui/material_ui.dart';
import 'package:mafqud/core/theme/theme_extensions.dart';

/// Text field with a real floating label, automatic password-visibility
/// toggle (no need to wire that up per-screen), and a focus glow that
/// reacts to the active [AppColorTokens] — so it looks correct in both
/// themes without any screen passing colors in.
class AppTextField extends StatefulWidget {
  const AppTextField({
    required this.label,
    this.hintText,
    this.controller,
    this.prefixIcon,
    this.obscureText = false,
    this.keyboardType,
    this.textInputAction,
    this.validator,
    this.onChanged,
    this.onFieldSubmitted,
    this.maxLines = 1,
    this.enabled = true,
    this.autofillHints,
    this.helperText,
    super.key,
  });

  final String label;
  final String? hintText;
  final TextEditingController? controller;
  final IconData? prefixIcon;
  final bool obscureText;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final String? Function(String?)? validator;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onFieldSubmitted;
  final int maxLines;
  final bool enabled;
  final Iterable<String>? autofillHints;
  final String? helperText;

  @override
  State<AppTextField> createState() => _AppTextFieldState();
}

class _AppTextFieldState extends State<AppTextField> {
  late bool _obscured = widget.obscureText;
  final _focusNode = FocusNode();
  bool _focused = false;

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(() {
      if (mounted) setState(() => _focused = _focusNode.hasFocus);
    });
  }

  @override
  void didUpdateWidget(covariant AppTextField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.obscureText != widget.obscureText) {
      _obscured = widget.obscureText;
    }
  }

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        boxShadow: _focused
            ? [BoxShadow(color: t.brandPrimary.withValues(alpha: 0.14), blurRadius: 14, offset: const Offset(0, 4))]
            : null,
      ),
      child: TextFormField(
        controller: widget.controller,
        focusNode: _focusNode,
        obscureText: _obscured,
        keyboardType: widget.keyboardType,
        textInputAction: widget.textInputAction,
        validator: widget.validator,
        onChanged: widget.onChanged,
        onFieldSubmitted: widget.onFieldSubmitted,
        maxLines: widget.obscureText ? 1 : widget.maxLines,
        enabled: widget.enabled,
        autofillHints: widget.autofillHints,
        style: TextStyle(fontSize: 14.5, color: t.textPrimary, fontWeight: FontWeight.w600),
        decoration: InputDecoration(
          labelText: widget.label,
          hintText: widget.hintText,
          helperText: widget.helperText,
          helperMaxLines: 2,
          filled: true,
          fillColor: _focused ? t.inputFillFocused : t.inputFill,
          prefixIcon: widget.prefixIcon == null
              ? null
              : Icon(widget.prefixIcon, color: _focused ? t.brandPrimary : t.textMuted, size: 20),
          suffixIcon: widget.obscureText
              ? IconButton(
                  splashRadius: 20,
                  tooltip: _obscured
                      ? (Localizations.maybeLocaleOf(context)?.languageCode == 'ar'
                            ? 'إظهار كلمة المرور'
                            : 'Show password')
                      : (Localizations.maybeLocaleOf(context)?.languageCode == 'ar'
                            ? 'إخفاء كلمة المرور'
                            : 'Hide password'),
                  icon: Icon(
                    _obscured ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                    color: t.textMuted,
                    size: 20,
                  ),
                  onPressed: () => setState(() => _obscured = !_obscured),
                )
              : null,
        ),
      ),
    );
  }
}
