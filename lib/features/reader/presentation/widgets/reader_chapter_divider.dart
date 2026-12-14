import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_sizes.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/format.dart';
import '../reader_metrics.dart';
import '../reader_palette.dart';

/// The only mark between two chapters: a faint line with the chapter number.
class ReaderChapterDivider extends StatelessWidget {
  const ReaderChapterDivider({
    required this.number,
    required this.palette,
    super.key,
  });

  final double number;
  final ReaderPalette palette;

  @override
  Widget build(BuildContext context) {
    final Color line = palette.subtle.withValues(alpha: 0.28);

    return SizedBox(
      height: ReaderMetrics.dividerHeight,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSizes.huge),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Flexible(child: Container(height: 1, color: line)),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSizes.md),
                child: Text(
                  context.l10n.chapterNumber(formatChapterNumber(number)),
                  style: AppTextStyles.label.copyWith(
                    fontSize: 11.5,
                    color: palette.subtle,
                  ),
                ),
              ),
              Flexible(child: Container(height: 1, color: line)),
            ],
          ),
        ),
      ),
    );
  }
}
