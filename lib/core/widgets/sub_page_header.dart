import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../constants/app_sizes.dart';
import '../theme/app_text_styles.dart';

/// Back button, large title and optional actions for sub pages.
class SubPageHeader extends StatelessWidget {
  const SubPageHeader({
    required this.title,
    this.actions = const <Widget>[],
    this.onTitleLongPress,
    super.key,
  });

  final String title;
  final List<Widget> actions;
  final VoidCallback? onTitleLongPress;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final bool rtl = Directionality.of(context) == TextDirection.rtl;

    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppSizes.md,
        AppSizes.sm,
        AppSizes.sm,
        AppSizes.sm,
      ),
      child: Row(
        children: <Widget>[
          IconButton(
            onPressed: () => Navigator.of(context).maybePop(),
            tooltip: MaterialLocalizations.of(context).backButtonTooltip,
            icon: Icon(
              rtl
                  ? PhosphorIconsRegular.arrowRight
                  : PhosphorIconsRegular.arrowLeft,
              color: scheme.onSurface,
            ),
          ),
          const SizedBox(width: AppSizes.xs),
          Expanded(
            child: GestureDetector(
              onLongPress: onTitleLongPress,
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.display.copyWith(
                  fontSize: 26,
                  color: scheme.onSurface,
                ),
              ),
            ),
          ),
          ...actions,
        ],
      ),
    );
  }
}
