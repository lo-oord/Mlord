import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../core/constants/app_sizes.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/sub_page_header.dart';

class LegalPage extends StatelessWidget {
  const LegalPage({required this.isPrivacy, super.key});

  final bool isPrivacy;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final AppLocalizations l10n = context.l10n;
    final String title = isPrivacy ? l10n.legalPrivacyTitle : l10n.legalTermsTitle;
    final String body = isPrivacy ? l10n.legalPrivacyBody : l10n.legalTermsBody;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: <Widget>[
            SubPageHeader(title: title),
            Expanded(
              child: SingleChildScrollView(
                physics: const ClampingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(
                  AppSizes.pageHorizontalPadding,
                  AppSizes.sm,
                  AppSizes.pageHorizontalPadding,
                  AppSizes.xxxl,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Text(
                      l10n.legalLastUpdated('2026-12-17'),
                      style: AppTextStyles.label.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: AppSizes.lg),
                    Text(
                      body,
                      style: AppTextStyles.body.copyWith(
                        color: scheme.onSurface,
                        height: 1.7,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Shows the terms or privacy policy in a dialog when navigation is blocked
/// (for example above the complete-profile overlay).
Future<void> showLegalDialog(BuildContext context, {required bool privacy}) {
  final AppLocalizations l10n = context.l10n;
  final String title = privacy ? l10n.legalPrivacyTitle : l10n.legalTermsTitle;
  final String body = privacy ? l10n.legalPrivacyBody : l10n.legalTermsBody;
  return showDialog<void>(
    context: context,
    builder: (BuildContext dialogContext) {
      final ColorScheme scheme = Theme.of(dialogContext).colorScheme;
      return AlertDialog(
        title: Row(
          children: <Widget>[
            Icon(
              privacy
                  ? PhosphorIconsRegular.shieldCheck
                  : PhosphorIconsRegular.bookOpen,
              color: scheme.primary,
              size: 22,
            ),
            const SizedBox(width: AppSizes.sm),
            Expanded(
              child: Text(
                title,
                style: AppTextStyles.title.copyWith(color: scheme.onSurface),
              ),
            ),
          ],
        ),
        content: SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(
            child: Text(
              body,
              style: AppTextStyles.body.copyWith(
                color: scheme.onSurface,
                height: 1.6,
              ),
            ),
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(l10n.cancel),
          ),
        ],
      );
    },
  );
}
