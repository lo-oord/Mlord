import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../../core/constants/app_sizes.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_text_styles.dart';
import 'auth_widgets.dart';

/// Unified guest prompt shown whenever a guest tries to use the library.
Future<void> showGuestLibraryPrompt(BuildContext context) async {
  final GoRouter router = GoRouter.of(context);
  final ColorScheme scheme = Theme.of(context).colorScheme;
  final AppLocalizations l10n = context.l10n;
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: scheme.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(AppSizes.radiusXl),
      ),
    ),
    builder: (BuildContext sheetContext) {
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSizes.xl,
            AppSizes.xl,
            AppSizes.xl,
            AppSizes.lg,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Center(
                child: Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerHigh,
                    shape: BoxShape.circle,
                    border: Border.all(color: scheme.outlineVariant),
                  ),
                  child: Icon(
                    PhosphorIconsRegular.books,
                    size: 28,
                    color: scheme.primary,
                  ),
                ),
              ),
              const SizedBox(height: AppSizes.lg),
              Text(
                l10n.guestLibraryTitle,
                textAlign: TextAlign.center,
                style: AppTextStyles.title.copyWith(
                  fontSize: 18,
                  color: scheme.onSurface,
                ),
              ),
              const SizedBox(height: AppSizes.xl),
              AuthButton(
                label: l10n.authSignIn,
                onPressed: () {
                  Navigator.of(sheetContext).pop();
                  router.push(AppRoutes.login);
                },
              ),
              const SizedBox(height: AppSizes.sm),
              AuthButton(
                label: l10n.authSignUp,
                onPressed: () {
                  Navigator.of(sheetContext).pop();
                  router.push(AppRoutes.register);
                },
                variant: AuthButtonVariant.secondary,
              ),
              const SizedBox(height: AppSizes.xs),
              TextButton(
                onPressed: () => Navigator.of(sheetContext).pop(),
                child: Text(
                  l10n.guestLibraryLater,
                  style: AppTextStyles.label.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

/// Empty state for the library tab of a guest.
class GuestLibraryEmptyView extends StatelessWidget {
  const GuestLibraryEmptyView({super.key});

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final AppLocalizations l10n = context.l10n;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSizes.xxl),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 340),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Center(
                child: Container(
                  width: 84,
                  height: 84,
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerHigh,
                    shape: BoxShape.circle,
                    border: Border.all(color: scheme.outlineVariant),
                  ),
                  child: Icon(
                    PhosphorIconsRegular.books,
                    size: 38,
                    color: scheme.primary,
                  ),
                ),
              ),
              const SizedBox(height: AppSizes.lg),
              Text(
                l10n.guestLibraryTitle,
                textAlign: TextAlign.center,
                style: AppTextStyles.title.copyWith(
                  fontSize: 18,
                  color: scheme.onSurface,
                ),
              ),
              const SizedBox(height: AppSizes.xl),
              AuthButton(
                label: l10n.authSignIn,
                onPressed: () => context.push(AppRoutes.login),
              ),
              const SizedBox(height: AppSizes.sm),
              AuthButton(
                label: l10n.authSignUp,
                onPressed: () => context.push(AppRoutes.register),
                variant: AuthButtonVariant.secondary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
