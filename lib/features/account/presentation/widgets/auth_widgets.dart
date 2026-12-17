import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../../core/constants/app_sizes.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';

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
    borderSide: BorderSide(color: scheme.outlineVariant),
  );
  return InputDecoration(
    labelText: label,
    hintText: hintText,
    prefixText: prefixText,
    prefixIcon: prefixIcon,
    suffixIcon: suffixIcon,
    helperText: helperText,
    helperMaxLines: 2,
    errorText: errorText,
    errorMaxLines: 2,
    counterText: counterText,
    enabled: enabled,
    filled: true,
    fillColor: scheme.surface,
    contentPadding: const EdgeInsets.symmetric(
      horizontal: AppSizes.lg,
      vertical: AppSizes.md + 2,
    ),
    border: border,
    enabledBorder: border,
    disabledBorder: border.copyWith(
      borderSide: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.5)),
    ),
    focusedBorder: border.copyWith(
      borderSide: BorderSide(color: scheme.primary, width: 1.5),
    ),
    errorBorder: border.copyWith(borderSide: BorderSide(color: scheme.error)),
    focusedErrorBorder: border.copyWith(
      borderSide: BorderSide(color: scheme.error, width: 1.5),
    ),
    labelStyle: AppTextStyles.body.copyWith(color: scheme.onSurfaceVariant),
    floatingLabelStyle: AppTextStyles.label.copyWith(color: scheme.primary),
    hintStyle: AppTextStyles.body.copyWith(
      color: scheme.onSurfaceVariant.withValues(alpha: 0.6),
    ),
    helperStyle: AppTextStyles.label.copyWith(color: scheme.onSurfaceVariant),
    errorStyle: AppTextStyles.label.copyWith(color: scheme.error),
    counterStyle: AppTextStyles.label.copyWith(color: scheme.onSurfaceVariant),
  );
}

/// Shared layout of every account screen: back button, icon, title and a
/// centered scroll view that survives the keyboard and large text.
class AuthScaffold extends StatelessWidget {
  const AuthScaffold({
    required this.title,
    required this.child,
    this.subtitle,
    this.icon,
    this.showBack = true,
    super.key,
  });

  final String title;
  final String? subtitle;
  final IconData? icon;
  final Widget child;
  final bool showBack;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final bool rtl = Directionality.of(context) == TextDirection.rtl;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: <Widget>[
            SizedBox(
              height: 52,
              child: Row(
                children: <Widget>[
                  if (showBack)
                    Padding(
                      padding: const EdgeInsetsDirectional.only(start: AppSizes.xs),
                      child: IconButton(
                        onPressed: () => Navigator.of(context).maybePop(),
                        tooltip: MaterialLocalizations.of(context).backButtonTooltip,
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
                padding: EdgeInsets.fromLTRB(
                  AppSizes.pageHorizontalPadding,
                  AppSizes.sm,
                  AppSizes.pageHorizontalPadding,
                  AppSizes.xxl + MediaQuery.viewInsetsOf(context).bottom,
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 460),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        if (icon != null) ...<Widget>[
                          Center(
                            child: Container(
                              width: 68,
                              height: 68,
                              decoration: BoxDecoration(
                                color: scheme.surfaceContainerHigh,
                                shape: BoxShape.circle,
                                border: Border.all(color: scheme.outlineVariant),
                              ),
                              child: Icon(icon, size: 30, color: scheme.primary),
                            ),
                          ),
                          const SizedBox(height: AppSizes.lg),
                        ],
                        Text(
                          title,
                          textAlign: TextAlign.center,
                          style: AppTextStyles.display.copyWith(
                            fontSize: 28,
                            color: scheme.onSurface,
                          ),
                        ),
                        if (subtitle != null) ...<Widget>[
                          const SizedBox(height: AppSizes.sm),
                          Text(
                            subtitle!,
                            textAlign: TextAlign.center,
                            style: AppTextStyles.body.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                        const SizedBox(height: AppSizes.xxl),
                        child,
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class AuthButton extends StatelessWidget {
  const AuthButton({
    required this.label,
    required this.onPressed,
    this.loading = false,
    this.icon,
    this.variant = AuthButtonVariant.primary,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  final IconData? icon;
  final AuthButtonVariant variant;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final bool enabled = onPressed != null && !loading;
    final Widget child = loading
        ? SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(
              strokeWidth: 2.2,
              color: variant == AuthButtonVariant.primary
                  ? scheme.onPrimary
                  : scheme.primary,
            ),
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              if (icon != null) ...<Widget>[
                Icon(icon, size: 18),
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
      padding: const EdgeInsets.symmetric(horizontal: AppSizes.xl),
      shape: const StadiumBorder(),
      backgroundColor: variant == AuthButtonVariant.primary
          ? scheme.primary
          : scheme.surfaceContainerHigh,
      foregroundColor: variant == AuthButtonVariant.primary
          ? scheme.onPrimary
          : scheme.onSurface,
      side: variant == AuthButtonVariant.secondary
          ? BorderSide(color: scheme.outlineVariant)
          : null,
    );

    return FilledButton(
      onPressed: enabled ? onPressed : null,
      style: style,
      child: child,
    );
  }
}

enum AuthButtonVariant { primary, secondary }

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
    return AuthButton(
      label: context.l10n.authContinueGoogle,
      onPressed: onPressed,
      loading: loading,
      icon: PhosphorIconsRegular.googleLogo,
      variant: AuthButtonVariant.secondary,
    );
  }
}

class AuthPasswordField extends StatefulWidget {
  const AuthPasswordField({
    required this.controller,
    required this.label,
    this.helperText,
    this.errorText,
    this.textInputAction = TextInputAction.done,
    this.onSubmitted,
    this.autofillHints,
    this.enabled = true,
    super.key,
  });

  final TextEditingController controller;
  final String label;
  final String? helperText;
  final String? errorText;
  final TextInputAction textInputAction;
  final ValueChanged<String>? onSubmitted;
  final Iterable<String>? autofillHints;
  final bool enabled;

  @override
  State<AuthPasswordField> createState() => _AuthPasswordFieldState();
}

class _AuthPasswordFieldState extends State<AuthPasswordField> {
  bool _obscure = true;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    return TextField(
      controller: widget.controller,
      obscureText: _obscure,
      enabled: widget.enabled,
      autocorrect: false,
      enableSuggestions: false,
      keyboardType: TextInputType.visiblePassword,
      textInputAction: widget.textInputAction,
      autofillHints: widget.autofillHints,
      onSubmitted: widget.onSubmitted,
      style: AppTextStyles.body,
      decoration: authInputDecoration(
        context,
        label: widget.label,
        prefixIcon: const Icon(PhosphorIconsRegular.lock, size: 19),
        helperText: widget.helperText,
        errorText: widget.errorText,
        suffixIcon: IconButton(
          onPressed: () => setState(() => _obscure = !_obscure),
          tooltip: _obscure ? l10n.authShowPassword : l10n.authHidePassword,
          icon: Icon(
            _obscure ? PhosphorIconsRegular.eye : PhosphorIconsRegular.eyeSlash,
            size: 19,
          ),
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

class PasswordStrengthBar extends StatelessWidget {
  const PasswordStrengthBar({required this.password, super.key});

  final String password;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final AppLocalizations l10n = context.l10n;
    if (password.isEmpty) return const SizedBox.shrink();
    final PasswordStrength strength = passwordStrength(password);
    final Color color = switch (strength) {
      PasswordStrength.weak => scheme.error,
      PasswordStrength.medium => AppColors.gold,
      PasswordStrength.strong => AppColors.statusOngoing,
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

    return Padding(
      padding: const EdgeInsets.only(top: AppSizes.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              for (int i = 0; i < 3; i++) ...<Widget>[
                if (i > 0) const SizedBox(width: AppSizes.xs),
                Expanded(
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    height: 5,
                    decoration: BoxDecoration(
                      color: i < active
                          ? color
                          : scheme.surfaceContainerHigh,
                      borderRadius: BorderRadius.circular(AppSizes.radiusPill),
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: AppSizes.xs),
          Text(
            '${l10n.authPasswordStrengthLabel}: $label',
            style: AppTextStyles.label.copyWith(
              fontSize: 11.5,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
