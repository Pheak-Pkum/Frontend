import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';

class CustomButton extends StatelessWidget {
  const CustomButton({
    super.key,
    required this.text,
    this.onPressed,
    this.isLoading = false,
    this.type = ButtonType.primary,
    this.width,
    this.height = 56,
    this.icon,
    this.textStyle,
  });

  final String text;
  final VoidCallback? onPressed;
  final bool isLoading;
  final ButtonType type;
  final double? width;
  final double height;
  final IconData? icon;
  final TextStyle? textStyle;

  static const double _kRadius = 16.0;
  static const double _kShadow = 5.0; // chunky 3D bottom edge thickness

  @override
  Widget build(BuildContext context) {
    final scheme = _getColorScheme(type);
    final disabled = isLoading || onPressed == null;
    final bg = disabled
        ? scheme.background.withValues(alpha: 0.5)
        : scheme.background;
    final fg = disabled
        ? scheme.foreground.withValues(alpha: 0.5)
        : scheme.foreground;

    final hasShadow = type != ButtonType.outline && type != ButtonType.ghost;

    return SizedBox(
      width: width,
      height: height,
      child: IgnorePointer(
        ignoring: disabled,
        child: Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(_kRadius),
            border: type == ButtonType.outline
                ? Border.all(color: AppTheme.primary, width: 1.5)
                : null,
            boxShadow: disabled || !hasShadow
                ? const []
                : [
                    BoxShadow(
                      color: AppTheme.darker(scheme.background)
                          .withValues(alpha: 0.4),
                      offset: const Offset(0, _kShadow),
                      blurRadius: 0,
                      spreadRadius: 0,
                    ),
                  ],
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(_kRadius),
              onTap: disabled ? null : onPressed,
              child: Center(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (icon != null) ...[
                      Icon(icon, size: 20, color: fg),
                      const SizedBox(width: 12),
                    ],
                    Flexible(
                      child: Text(
                        text,
                        textAlign: TextAlign.center,
                        overflow: TextOverflow.ellipsis,
                        style:
                            textStyle ??
                            TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: fg,
                              fontFamily: 'Noto Sans Khmer',
                            ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  _ButtonColorScheme _getColorScheme(ButtonType type) {
    switch (type) {
      case ButtonType.primary:
        return _ButtonColorScheme(AppTheme.primary, AppTheme.textOnColor);
      case ButtonType.secondary:
        return _ButtonColorScheme(AppTheme.secondary, AppTheme.ink);
      case ButtonType.success:
        return _ButtonColorScheme(AppTheme.success, AppTheme.textOnColor);
      case ButtonType.error:
        return _ButtonColorScheme(AppTheme.accentOrange, AppTheme.textOnColor);
      case ButtonType.outline:
        return _ButtonColorScheme(AppTheme.surface, AppTheme.primary);
      case ButtonType.ghost:
        return _ButtonColorScheme(AppTheme.surface, AppTheme.textSecondary);
    }
  }
}

enum ButtonType { primary, secondary, success, error, outline, ghost }

class _ButtonColorScheme {
  final Color background;
  final Color foreground;

  _ButtonColorScheme(this.background, this.foreground);
}
