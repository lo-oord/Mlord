import 'dart:math' as math;

import 'package:flutter_animate/flutter_animate.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../../core/constants/app_sizes.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_text_styles.dart';

/// Kept for dialogs that still build a plain [InputDecoration].
InputDecoration authInputDecoration(
  BuildContext context, {
  required String label,
  String? hintText,
  String? prefixText,
  Widget? prefixIcon,
  Widget? suffixIcon,
  String? helperText,
  String? errorText,
  String? counterText,
  bool enabled = true,
}) {
  final ColorScheme scheme = Theme.of(context).colorScheme;
  final OutlineInputBorder border = OutlineInputBorder(
    borderRadius: BorderRadius.circular(AppSizes.radiusMd),
    borderSide: BorderSide(
      color: errorText != null ? scheme.error : scheme.outlineVariant,
    ),
  );
  return InputDecoration(
    labelText: label,
    hintText: hintText,
    prefixText: prefixText,
    prefixIcon: prefixIcon,
    suffixIcon: suffixIcon,
    prefixIconConstraints: const BoxConstraints(
      minWidth: 48,
      minHeight: 48,
      maxWidth: 48,
      maxHeight: 48,
    ),
    suffixIconConstraints: const BoxConstraints(
      minWidth: 48,
      minHeight: 48,
      maxWidth: 48,
      maxHeight: 48,
    ),
    helperText: helperText,
    helperMaxLines: 1,
    errorText: errorText,
    errorMaxLines: 1,
    counterText: counterText,
    enabled: enabled,
    filled: true,
    fillColor: scheme.surface,
    contentPadding: const EdgeInsets.symmetric(
      horizontal: AppSizes.md,
      vertical: AppSizes.lg,
    ),
    border: border,
    enabledBorder: border,
    disabledBorder: border.copyWith(
      borderSide: BorderSide(
        color: scheme.outlineVariant.withValues(alpha: 0.5),
      ),
    ),
    focusedBorder: border.copyWith(
      borderSide: BorderSide(color: scheme.primary, width: 1.5),
    ),
    errorBorder: border.copyWith(borderSide: BorderSide(color: scheme.error)),
    focusedErrorBorder: border.copyWith(
      borderSide: BorderSide(color: scheme.error, width: 1.5),
    ),
    labelStyle: AppTextStyles.body.copyWith(
      fontSize: 14,
      color: scheme.onSurfaceVariant,
    ),
    floatingLabelStyle: AppTextStyles.label.copyWith(
      fontSize: 12.5,
      color: scheme.primary,
    ),
    hintStyle: AppTextStyles.body.copyWith(
      fontSize: 14,
      color: scheme.onSurfaceVariant.withValues(alpha: 0.6),
    ),
    helperStyle: AppTextStyles.label.copyWith(
      fontSize: 11.5,
      color: scheme.onSurfaceVariant,
    ),
    errorStyle: AppTextStyles.label.copyWith(
      fontSize: 11.5,
      color: scheme.error,
    ),
    counterStyle: AppTextStyles.label.copyWith(color: scheme.onSurfaceVariant),
  );
}

bool _reduceMotion(BuildContext context) =>
    MediaQuery.maybeOf(context)?.disableAnimations ?? false;

/// Shared account scaffold: back button, logo/icon, short title and a centered
/// form that follows the keyboard and stays inside [SafeArea].
class AuthScaffold extends StatelessWidget {
  const AuthScaffold({
    required this.title,
    required this.child,
    this.subtitle,
    this.icon,
    this.showLogo = false,
    this.showBack = true,
    this.onBack,
    super.key,
  });

  final String title;
  final String? subtitle;
  final IconData? icon;
  final bool showLogo;
  final bool showBack;
  final VoidCallback? onBack;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final bool rtl = Directionality.of(context) == TextDirection.rtl;
    final bool reduceMotion = _reduceMotion(context);
    final double keyboard = MediaQuery.viewInsetsOf(context).bottom;

    final Widget content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (showLogo) ...<Widget>[
          Center(
            child: Image.asset(
              'assets/images/logo.png',
              height: 48,
              fit: BoxFit.contain,
            ),
          ),
          const SizedBox(height: AppSizes.lg),
        ] else if (icon != null) ...<Widget>[
          Center(
            child: Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: scheme.surfaceContainerHigh,
                shape: BoxShape.circle,
                border: Border.all(color: scheme.outlineVariant),
              ),
              child: Icon(icon, size: 28, color: scheme.primary),
            ),
          ),
          const SizedBox(height: AppSizes.lg),
        ],
        Text(
          title,
          textAlign: TextAlign.center,
          style: AppTextStyles.headline.copyWith(
            fontSize: 26,
            color: scheme.onSurface,
          ),
        ),
        if (subtitle != null && subtitle!.isNotEmpty) ...<Widget>[
          const SizedBox(height: AppSizes.sm),
          Text(
            subtitle!,
            textAlign: TextAlign.center,
            style: AppTextStyles.body.copyWith(color: scheme.onSurfaceVariant),
          ),
        ],
        const SizedBox(height: AppSizes.xxl),
        child,
      ],
    );

    return Scaffold(
      resizeToAvoidBottomInset: true,
      body: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: () => FocusScope.of(context).unfocus(),
        child: SafeArea(
          child: Column(
            children: <Widget>[
              SizedBox(
                height: 52,
                child: Row(
                  children: <Widget>[
                    if (showBack)
                      Padding(
                        padding: const EdgeInsetsDirectional.only(
                          start: AppSizes.xs,
                        ),
                        child: IconButton(
                          onPressed:
                              onBack ??
                              () => Navigator.of(context).maybePop(),
                          tooltip: MaterialLocalizations.of(
                            context,
                          ).backButtonTooltip,
                          icon: Icon(
                            rtl
                                ? PhosphorIconsRegular.arrowRight
                                : PhosphorIconsRegular.arrowLeft,
                            color: scheme.onSurface,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  physics: const ClampingScrollPhysics(),
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: EdgeInsets.fromLTRB(
                    AppSizes.pageHorizontalPadding,
                    AppSizes.sm,
                    AppSizes.pageHorizontalPadding,
                    AppSizes.xxxl + keyboard,
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 420),
                      child: reduceMotion
                          ? content
                          : content
                                .animate()
                                .fadeIn(
                                  duration: const Duration(milliseconds: 220),
                                  curve: Curves.easeOut,
                                )
                                .slideY(
                                  begin: 0.025,
                                  duration: const Duration(milliseconds: 220),
                                  curve: Curves.easeOutCubic,
                                ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

enum AuthButtonVariant { primary, secondary }

class AuthButton extends StatelessWidget {
  const AuthButton({
    required this.label,
    required this.onPressed,
    this.loading = false,
    this.success = false,
    this.icon,
    this.variant = AuthButtonVariant.primary,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  final bool success;
  final IconData? icon;
  final AuthButtonVariant variant;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final AppSemanticColors semantic = AppSemanticColors.of(context);
    final bool primary = variant == AuthButtonVariant.primary;
    final bool enabled = onPressed != null && !loading && !success;

    final Widget labelContent = Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        if (success) ...<Widget>[
          Icon(
            PhosphorIconsRegular.checkCircle,
            size: 19,
            color: primary ? scheme.onPrimary : semantic.success,
          ),
          const SizedBox(width: AppSizes.sm),
        ] else if (icon != null) ...<Widget>[
          Icon(icon, size: 19),
          const SizedBox(width: AppSizes.sm),
        ],
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.title.copyWith(
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );

    final ButtonStyle style = FilledButton.styleFrom(
      minimumSize: const Size.fromHeight(52),
      padding: const EdgeInsets.symmetric(horizontal: AppSizes.lg),
      shape: const StadiumBorder(),
      backgroundColor: primary ? scheme.primary : scheme.surface,
      foregroundColor: primary ? scheme.onPrimary : scheme.onSurface,
      disabledBackgroundColor: primary
          ? scheme.primary.withValues(alpha: 0.32)
          : scheme.surfaceContainerHigh,
      disabledForegroundColor: scheme.onSurfaceVariant.withValues(alpha: 0.65),
      side: primary ? null : BorderSide(color: scheme.outlineVariant),
    );

    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      child: SizedBox(
        width: double.infinity,
        height: 52,
        child: FilledButton(
          onPressed: enabled ? onPressed : null,
          style: style,
          child: Stack(
            alignment: Alignment.center,
            children: <Widget>[
              Opacity(opacity: loading ? 0 : 1, child: labelContent),
              if (loading)
                SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.2,
                    color: primary ? scheme.onPrimary : scheme.primary,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class OrDivider extends StatelessWidget {
  const OrDivider({super.key});

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    return Row(
      children: <Widget>[
        Expanded(child: Divider(color: scheme.outlineVariant, height: 1)),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSizes.md),
          child: Text(
            context.l10n.authOr,
            style: AppTextStyles.label.copyWith(color: scheme.onSurfaceVariant),
          ),
        ),
        Expanded(child: Divider(color: scheme.outlineVariant, height: 1)),
      ],
    );
  }
}

/// Google button with the official colored G mark, same height as [AuthButton].
class GoogleAuthButton extends StatelessWidget {
  const GoogleAuthButton({
    required this.onPressed,
    this.loading = false,
    super.key,
  });

  final VoidCallback? onPressed;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final String label = context.l10n.authContinueGoogle;
    final bool enabled = onPressed != null && !loading;

    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      child: SizedBox(
        width: double.infinity,
        height: 52,
        child: OutlinedButton(
          onPressed: enabled ? onPressed : null,
          style: OutlinedButton.styleFrom(
            minimumSize: const Size.fromHeight(52),
            padding: const EdgeInsets.symmetric(horizontal: AppSizes.lg),
            shape: const StadiumBorder(),
            backgroundColor: scheme.surface,
            foregroundColor: scheme.onSurface,
            disabledForegroundColor: scheme.onSurfaceVariant,
            side: BorderSide(color: scheme.outlineVariant),
          ),
          child: Stack(
            alignment: Alignment.center,
            children: <Widget>[
              Opacity(
                opacity: loading ? 0 : 1,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Container(
                      width: 22,
                      height: 22,
                      padding: const EdgeInsets.all(2),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Image.asset(
                        'assets/icons/google_g.png',
                        width: 18,
                        height: 18,
                        fit: BoxFit.contain,
                        filterQuality: FilterQuality.high,
                        semanticLabel: 'Google',
                      ),
                    ),
                    const SizedBox(width: AppSizes.md),
                    Flexible(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.title.copyWith(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (loading)
                SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.2,
                    color: scheme.primary,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 48dp tap target checkbox row shared by sign-up and Google profile setup.
class AuthCheckRow extends StatelessWidget {
  const AuthCheckRow({
    required this.value,
    required this.onChanged,
    required this.child,
    this.enabled = true,
    super.key,
  });

  final bool value;
  final ValueChanged<bool> onChanged;
  final Widget child;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    return Semantics(
      checked: value,
      enabled: enabled,
      child: InkWell(
        onTap: enabled ? () => onChanged(!value) : null,
        borderRadius: BorderRadius.circular(AppSizes.radiusSm),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: <Widget>[
              SizedBox(
                width: 28,
                height: 28,
                child: Checkbox(
                  value: value,
                  onChanged: enabled
                      ? (bool? next) => onChanged(next ?? false)
                      : null,
                  activeColor: scheme.primary,
                  checkColor: scheme.onPrimary,
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  visualDensity: VisualDensity.compact,
                ),
              ),
              const SizedBox(width: AppSizes.sm),
              Expanded(child: child),
            ],
          ),
        ),
      ),
    );
  }
}

/// Unified input used by every account screen.
class AuthTextField extends StatefulWidget {
  const AuthTextField({
    required this.controller,
    required this.label,
    this.prefixIcon,
    this.prefixText,
    this.suffix,
    this.errorText,
    this.statusText,
    this.statusColor,
    this.statusIcon,
    this.accentColor,
    this.onStatusTap,
    this.reserveStatusSpace = true,
    this.enabled = true,
    this.focusNode,
    this.keyboardType,
    this.textInputAction,
    this.autofillHints,
    this.obscureText = false,
    this.autocorrect,
    this.enableSuggestions,
    this.ltr = false,
    this.maxLength,
    this.maxLines = 1,
    this.minLines,
    this.textCapitalization = TextCapitalization.none,
    this.onChanged,
    this.onFocusLost,
    this.onSubmitted,
    this.autofocus = false,
    this.shakeCount = 0,
    this.hintText,
    super.key,
  });

  final TextEditingController controller;
  final String label;
  final IconData? prefixIcon;
  final String? prefixText;
  final Widget? suffix;
  final String? errorText;
  final String? statusText;
  final Color? statusColor;
  final IconData? statusIcon;
  final Color? accentColor;
  final VoidCallback? onStatusTap;
  final bool reserveStatusSpace;
  final bool enabled;
  final FocusNode? focusNode;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final Iterable<String>? autofillHints;
  final bool obscureText;
  final bool? autocorrect;
  final bool? enableSuggestions;
  final bool ltr;
  final int? maxLength;
  final int maxLines;
  final int? minLines;
  final TextCapitalization textCapitalization;
  final ValueChanged<String>? onChanged;
  final VoidCallback? onFocusLost;
  final ValueChanged<String>? onSubmitted;
  final bool autofocus;
  final int shakeCount;
  final String? hintText;

  @override
  State<AuthTextField> createState() => _AuthTextFieldState();
}

class _AuthTextFieldState extends State<AuthTextField>
    with SingleTickerProviderStateMixin {
  FocusNode? _ownedFocus;
  late bool _focused;
  late final AnimationController _shake = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 360),
  );

  FocusNode get _focus => widget.focusNode ?? (_ownedFocus ??= FocusNode());

  @override
  void initState() {
    super.initState();
    _focused = _focus.hasFocus;
    _focus.addListener(_onFocusChanged);
  }

  @override
  void didUpdateWidget(covariant AuthTextField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.focusNode != widget.focusNode) {
      final FocusNode old = oldWidget.focusNode ?? _ownedFocus!;
      old.removeListener(_onFocusChanged);
      _focus.addListener(_onFocusChanged);
      _focused = _focus.hasFocus;
    }
    if (widget.shakeCount != oldWidget.shakeCount) {
      _shake.forward(from: 0);
    }
  }

  void _onFocusChanged() {
    final bool next = _focus.hasFocus;
    if (next != _focused && mounted) {
      setState(() => _focused = next);
    }
    if (!next) widget.onFocusLost?.call();
  }

  @override
  void dispose() {
    _focus.removeListener(_onFocusChanged);
    _ownedFocus?.dispose();
    _shake.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final bool hasError =
        widget.errorText != null && widget.errorText!.isNotEmpty;
    final String? statusText = hasError ? widget.errorText : widget.statusText;
    final Color statusColor = hasError
        ? scheme.error
        : (widget.statusColor ?? scheme.onSurfaceVariant);
    final IconData? statusIcon = hasError ? null : widget.statusIcon;

    final Color idleBorder = hasError
        ? scheme.error
        : (widget.accentColor ?? scheme.outlineVariant);
    final Color activeBorder = hasError
        ? scheme.error
        : (widget.accentColor ?? scheme.primary);
    final Color labelColor = hasError
        ? scheme.error
        : (widget.accentColor ?? (_focused ? scheme.primary : scheme.onSurfaceVariant));

    OutlineInputBorder border(Color color, double width) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppSizes.radiusMd),
      borderSide: BorderSide(color: color, width: width),
    );

    final Widget field = TextFormField(
      controller: widget.controller,
      focusNode: _focus,
      enabled: widget.enabled,
      autofocus: widget.autofocus,
      obscureText: widget.obscureText,
      autocorrect: widget.autocorrect ?? (!widget.obscureText && !widget.ltr),
      enableSuggestions:
          widget.enableSuggestions ?? (!widget.obscureText && !widget.ltr),
      keyboardType: widget.keyboardType,
      textInputAction: widget.textInputAction,
      autofillHints: widget.autofillHints,
      maxLength: widget.maxLength,
      maxLines: widget.obscureText ? 1 : widget.maxLines,
      minLines: widget.obscureText ? 1 : widget.minLines,
      textCapitalization: widget.textCapitalization,
      textDirection: widget.ltr ? TextDirection.ltr : null,
      textAlign: widget.ltr ? TextAlign.left : TextAlign.start,
      style: AppTextStyles.body.copyWith(color: scheme.onSurface),
      scrollPadding: const EdgeInsets.only(bottom: 120),
      onChanged: widget.onChanged,
      onFieldSubmitted: widget.onSubmitted,
      decoration: InputDecoration(
        labelText: widget.label,
        hintText: widget.hintText,
        prefixText: widget.prefixText,
        prefixStyle: AppTextStyles.body.copyWith(
          color: scheme.onSurfaceVariant,
        ),
        hintMaxLines: 1,
        counterText: '',
        filled: true,
        fillColor: scheme.surface,
        constraints: const BoxConstraints(minHeight: 56),
        contentPadding: EdgeInsetsDirectional.only(
          start: widget.prefixIcon != null ? AppSizes.sm : AppSizes.lg,
          end: widget.suffix != null ? AppSizes.sm : AppSizes.lg,
          top: AppSizes.lg,
          bottom: AppSizes.lg,
        ),
        prefixIcon: widget.prefixIcon == null
            ? null
            : SizedBox(
                width: 48,
                height: 48,
                child: Center(
                  child: Icon(
                    widget.prefixIcon,
                    size: 20,
                    color: hasError
                        ? scheme.error
                        : (widget.accentColor ??
                              (_focused ? scheme.primary : scheme.onSurfaceVariant)),
                  ),
                ),
              ),
        prefixIconConstraints: const BoxConstraints(
          minWidth: 48,
          minHeight: 48,
          maxWidth: 48,
          maxHeight: 48,
        ),
        suffixIcon: widget.suffix == null
            ? null
            : SizedBox(
                width: 48,
                height: 48,
                child: Center(child: widget.suffix),
              ),
        suffixIconConstraints: const BoxConstraints(
          minWidth: 48,
          minHeight: 48,
          maxWidth: 48,
          maxHeight: 48,
        ),
        border: border(idleBorder, 1),
        enabledBorder: border(idleBorder, 1),
        disabledBorder: border(
          idleBorder.withValues(alpha: 0.5),
          1,
        ),
        focusedBorder: border(activeBorder, 1.5),
        errorBorder: border(scheme.error, 1),
        focusedErrorBorder: border(scheme.error, 1.5),
        labelStyle: AppTextStyles.body.copyWith(
          fontSize: 14,
          color: scheme.onSurfaceVariant,
        ),
        floatingLabelStyle: AppTextStyles.label.copyWith(
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
          color: labelColor,
        ),
        hintStyle: AppTextStyles.body.copyWith(
          fontSize: 14,
          color: scheme.onSurfaceVariant.withValues(alpha: 0.55),
        ),
      ),
    );

    final Widget statusLine = Align(
      alignment: AlignmentDirectional.centerStart,
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 160),
        switchInCurve: Curves.easeOut,
        switchOutCurve: Curves.easeIn,
        child: statusText == null || statusText.isEmpty
            ? const SizedBox.shrink()
            : Padding(
                key: ValueKey<String>('$statusText|$statusColor'),
                padding: const EdgeInsetsDirectional.only(
                  top: AppSizes.xs,
                  start: AppSizes.xs,
                ),
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: widget.onStatusTap,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      if (statusIcon != null) ...<Widget>[
                        Icon(statusIcon, size: 15, color: statusColor),
                        const SizedBox(width: AppSizes.xs),
                      ],
                      Flexible(
                        child: Text(
                          statusText,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.label.copyWith(
                            fontSize: 12,
                            color: statusColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
      ),
    );

    final Widget statusArea = widget.reserveStatusSpace
        ? SizedBox(height: 22, child: statusLine)
        : const SizedBox.shrink();

    final Widget content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        field,
        if (widget.reserveStatusSpace)
          statusArea
        else if (statusText != null && statusText.isNotEmpty) ...<Widget>[
          const SizedBox(height: AppSizes.xs),
          statusLine,
        ],
      ],
    );

    return AnimatedBuilder(
      animation: _shake,
      child: content,
      builder: (BuildContext context, Widget? child) {
        final double t = _shake.value;
        final double dx = t == 0 || t == 1
            ? 0
            : math.sin(t * math.pi * 4) * 6 * (1 - t);
        return Transform.translate(offset: Offset(dx, 0), child: child);
      },
    );
  }
}

class AuthPasswordField extends StatefulWidget {
  const AuthPasswordField({
    required this.controller,
    required this.label,
    this.helperText,
    this.errorText,
    this.statusText,
    this.statusColor,
    this.statusIcon,
    this.accentColor,
    this.textInputAction = TextInputAction.done,
    this.onSubmitted,
    this.onChanged,
    this.onFocusLost,
    this.autofillHints,
    this.focusNode,
    this.shakeCount = 0,
    this.enabled = true,
    super.key,
  });

  final TextEditingController controller;
  final String label;
  final String? helperText;
  final String? errorText;
  final String? statusText;
  final Color? statusColor;
  final IconData? statusIcon;
  final Color? accentColor;
  final TextInputAction textInputAction;
  final ValueChanged<String>? onSubmitted;
  final ValueChanged<String>? onChanged;
  final VoidCallback? onFocusLost;
  final Iterable<String>? autofillHints;
  final FocusNode? focusNode;
  final int shakeCount;
  final bool enabled;

  @override
  State<AuthPasswordField> createState() => _AuthPasswordFieldState();
}

class _AuthPasswordFieldState extends State<AuthPasswordField> {
  bool _obscure = true;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final ColorScheme scheme = Theme.of(context).colorScheme;
    return AuthTextField(
      controller: widget.controller,
      label: widget.label,
      prefixIcon: PhosphorIconsRegular.lock,
      enabled: widget.enabled,
      obscureText: _obscure,
      autocorrect: false,
      enableSuggestions: false,
      ltr: true,
      keyboardType: TextInputType.visiblePassword,
      textInputAction: widget.textInputAction,
      autofillHints: widget.autofillHints,
      focusNode: widget.focusNode,
      onSubmitted: widget.onSubmitted,
      onChanged: widget.onChanged,
      onFocusLost: widget.onFocusLost,
      shakeCount: widget.shakeCount,
      errorText: widget.errorText,
      statusText: widget.statusText ?? widget.helperText,
      statusColor: widget.statusColor,
      statusIcon: widget.statusIcon,
      accentColor: widget.accentColor,
      suffix: IconButton(
        onPressed: () => setState(() => _obscure = !_obscure),
        tooltip: _obscure ? l10n.authShowPassword : l10n.authHidePassword,
        padding: EdgeInsets.zero,
        constraints: const BoxConstraints.tightFor(width: 40, height: 40),
        style: IconButton.styleFrom(
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
        icon: Icon(
          _obscure ? PhosphorIconsRegular.eye : PhosphorIconsRegular.eyeSlash,
          size: 19,
          color: scheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

enum PasswordStrength { weak, medium, strong }

PasswordStrength passwordStrength(String password) {
  int score = 0;
  if (password.length >= 8) score += 1;
  if (password.length >= 12) score += 1;
  if (RegExp(r'[A-Za-z]').hasMatch(password) &&
      RegExp(r'[0-9]').hasMatch(password)) {
    score += 1;
  }
  if (RegExp(r'[^A-Za-z0-9]').hasMatch(password)) score += 1;
  if (password.length < 8) return PasswordStrength.weak;
  if (score >= 4) return PasswordStrength.strong;
  if (score >= 2) return PasswordStrength.medium;
  return PasswordStrength.weak;
}

bool _hasDigit(String password) => RegExp(r'[0-9]').hasMatch(password);

class PasswordStrengthBar extends StatelessWidget {
  const PasswordStrengthBar({required this.password, super.key});

  final String password;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final AppSemanticColors semantic = AppSemanticColors.of(context);
    final AppLocalizations l10n = context.l10n;
    if (password.isEmpty) return const SizedBox.shrink();
    final PasswordStrength strength = passwordStrength(password);
    final Color color = switch (strength) {
      PasswordStrength.weak => scheme.error,
      PasswordStrength.medium => AppColors.gold,
      PasswordStrength.strong => semantic.success,
    };
    final String label = switch (strength) {
      PasswordStrength.weak => l10n.authPasswordWeak,
      PasswordStrength.medium => l10n.authPasswordMedium,
      PasswordStrength.strong => l10n.authPasswordStrong,
    };
    final int active = switch (strength) {
      PasswordStrength.weak => 1,
      PasswordStrength.medium => 2,
      PasswordStrength.strong => 3,
    };
    final bool longEnough = password.length >= 8;
    final bool hasDigit = _hasDigit(password);

    return Padding(
      padding: const EdgeInsetsDirectional.only(
        top: AppSizes.xs,
        start: AppSizes.xs,
        end: AppSizes.xs,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              for (int i = 0; i < 3; i++) ...<Widget>[
                if (i > 0) const SizedBox(width: AppSizes.xs),
                Expanded(
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    height: 4,
                    decoration: BoxDecoration(
                      color: i < active
                          ? color
                          : scheme.outlineVariant.withValues(alpha: 0.6),
                      borderRadius: BorderRadius.circular(AppSizes.radiusPill),
                    ),
                  ),
                ),
              ],
              const SizedBox(width: AppSizes.sm),
              Text(
                label,
                style: AppTextStyles.label.copyWith(
                  fontSize: 11.5,
                  color: color,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSizes.sm),
          Wrap(
            spacing: AppSizes.sm,
            runSpacing: AppSizes.xs,
            children: <Widget>[
              _RequirementChip(
                label: l10n.authPasswordReqLength,
                met: longEnough,
              ),
              _RequirementChip(
                label: l10n.authPasswordReqNumber,
                met: hasDigit,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _RequirementChip extends StatelessWidget {
  const _RequirementChip({required this.label, required this.met});

  final String label;
  final bool met;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final AppSemanticColors semantic = AppSemanticColors.of(context);
    final Color color = met ? semantic.success : scheme.onSurfaceVariant;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSizes.sm,
        vertical: 3,
      ),
      decoration: BoxDecoration(
        color: met
            ? semantic.successContainer
            : scheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(AppSizes.radiusPill),
        border: Border.all(
          color: met
              ? semantic.success.withValues(alpha: 0.5)
              : scheme.outlineVariant,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(
            PhosphorIconsRegular.check,
            size: 11,
            color: color,
          ),
          const SizedBox(width: 3),
          Text(
            label,
            style: AppTextStyles.label.copyWith(fontSize: 11, color: color),
          ),
        ],
      ),
    );
  }
}

