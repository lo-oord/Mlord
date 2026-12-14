import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_sizes.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_text_styles.dart';

/// Genre chips and a description that expands on demand.
class DetailsAbout extends StatefulWidget {
  const DetailsAbout({
    required this.genres,
    required this.description,
    super.key,
  });

  final List<String> genres;
  final String description;

  @override
  State<DetailsAbout> createState() => _DetailsAboutState();
}

class _DetailsAboutState extends State<DetailsAbout> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Wrap(
          spacing: AppSizes.sm,
          runSpacing: AppSizes.sm,
          children: <Widget>[
            for (final String genre in widget.genres)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSizes.lg,
                  vertical: AppSizes.sm,
                ),
                decoration: BoxDecoration(
                  color: scheme.onSurface.withValues(alpha: 0.07),
                  borderRadius: BorderRadius.circular(AppSizes.radiusPill),
                ),
                child: Text(
                  genre,
                  style: AppTextStyles.label.copyWith(
                    color: scheme.onSurface,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: AppSizes.lg),
        AnimatedSize(
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOutCubic,
          alignment: AlignmentDirectional.topStart,
          child: Text(
            widget.description,
            maxLines: _expanded ? null : 3,
            overflow: _expanded ? TextOverflow.visible : TextOverflow.ellipsis,
            style: AppTextStyles.body.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        ),
        GestureDetector(
          onTap: () => setState(() => _expanded = !_expanded),
          behavior: HitTestBehavior.opaque,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSizes.sm),
            child: Text(
              _expanded
                  ? AppStrings.detailsShowLess
                  : AppStrings.detailsShowMore,
              style: AppTextStyles.label.copyWith(
                fontWeight: FontWeight.w600,
                color: scheme.primary,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
