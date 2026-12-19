import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../../core/constants/app_sizes.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../application/birth_date.dart';
import 'auth_widgets.dart';

const List<String> _monthsAr = <String>[
  'يناير',
  'فبراير',
  'مارس',
  'أبريل',
  'مايو',
  'يونيو',
  'يوليو',
  'أغسطس',
  'سبتمبر',
  'أكتوبر',
  'نوفمبر',
  'ديسمبر',
];

const List<String> _monthsEn = <String>[
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

String _monthName(int month, bool arabic) {
  final List<String> list = arabic ? _monthsAr : _monthsEn;
  return list[(month - 1).clamp(0, 11)];
}

String formatBirthDate(DateTime date, {required bool arabic}) {
  final String month = _monthName(date.month, arabic);
  return arabic
      ? '${date.day} $month ${date.year}'
      : '$month ${date.day}, ${date.year}';
}

/// Opens the three-dropdown day/month/year picker in a bottom sheet.
Future<DateTime?> showBirthDatePicker(
  BuildContext context, {
  DateTime? initial,
}) {
  return showModalBottomSheet<DateTime>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Theme.of(context).colorScheme.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppSizes.radiusXl)),
    ),
    builder: (BuildContext sheetContext) => _BirthDateSheet(initial: initial),
  );
}

class BirthDateField extends StatelessWidget {
  const BirthDateField({
    required this.value,
    required this.onChanged,
    this.enabled = true,
    this.errorText,
    super.key,
  });

  final DateTime? value;
  final ValueChanged<DateTime> onChanged;
  final bool enabled;
  final String? errorText;

  Future<void> _pick(BuildContext context) async {
    final DateTime? picked = await showBirthDatePicker(context, initial: value);
    if (picked != null) onChanged(picked);
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final bool arabic = Localizations.localeOf(context).languageCode == 'ar';
    final bool hasError = errorText != null && errorText!.isNotEmpty;

    return Semantics(
      button: true,
      enabled: enabled,
      label: l10n.authBirthDate,
      child: InkWell(
        onTap: enabled ? () => _pick(context) : null,
        borderRadius: BorderRadius.circular(AppSizes.radiusMd),
        child: InputDecorator(
          isEmpty: false,
          decoration: authInputDecoration(
            context,
            label: l10n.authBirthDate,
            errorText: errorText,
            prefixIcon: Icon(
              PhosphorIconsRegular.cake,
              size: 20,
              color: hasError ? scheme.error : scheme.onSurfaceVariant,
            ),
          ),
          child: Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  value == null
                      ? l10n.authBirthDateHint
                      : formatBirthDate(value!, arabic: arabic),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.body.copyWith(
                    color: value == null
                        ? scheme.onSurfaceVariant.withValues(alpha: 0.65)
                        : scheme.onSurface,
                  ),
                ),
              ),
              Icon(
                PhosphorIconsRegular.calendarBlank,
                size: 18,
                color: scheme.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BirthDateSheet extends StatefulWidget {
  const _BirthDateSheet({this.initial});

  final DateTime? initial;

  @override
  State<_BirthDateSheet> createState() => _BirthDateSheetState();
}

class _BirthDateSheetState extends State<_BirthDateSheet> {
  late int _year;
  late int _month;
  late int _day;

  @override
  void initState() {
    super.initState();
    final DateTime now = DateTime.now();
    final DateTime base = widget.initial ?? DateTime(now.year - 18, 1, 1);
    _year = base.year;
    _month = base.month;
    _day = base.day;
  }

  void _setYear(int year) {
    setState(() {
      _year = year;
      _day = clampDay(_year, _month, _day);
    });
  }

  void _setMonth(int month) {
    setState(() {
      _month = month;
      _day = clampDay(_year, _month, _day);
    });
  }

  Widget _dropdown({
    required int value,
    required List<int> items,
    required String Function(int) label,
    required ValueChanged<int> onChanged,
  }) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    return DropdownButtonFormField<int>(
      initialValue: value,
      isExpanded: true,
      menuMaxHeight: 300,
      decoration: InputDecoration(
        isDense: true,
        filled: true,
        fillColor: scheme.surfaceContainerHigh,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSizes.sm,
          vertical: AppSizes.sm,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppSizes.radiusSm),
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),
      ),
      style: AppTextStyles.body.copyWith(
        fontSize: 14,
        color: scheme.onSurface,
      ),
      items: <DropdownMenuItem<int>>[
        for (final int item in items)
          DropdownMenuItem<int>(value: item, child: Text(label(item))),
      ],
      onChanged: (int? next) {
        if (next != null) onChanged(next);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final AppLocalizations l10n = context.l10n;
    final bool arabic = Localizations.localeOf(context).languageCode == 'ar';
    final int maxDay = daysInMonth(_year, _month);
    final List<int> years = birthDateYears();
    if (!years.contains(_year)) years.insert(0, _year);

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          AppSizes.xl,
          AppSizes.lg,
          AppSizes.xl,
          AppSizes.lg + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(
              l10n.authBirthDate,
              style: AppTextStyles.title.copyWith(color: scheme.onSurface),
            ),
            const SizedBox(height: AppSizes.lg),
            Row(
              children: <Widget>[
                Expanded(
                  flex: 4,
                  child: _dropdown(
                    value: _day,
                    items: <int>[for (int d = 1; d <= maxDay; d++) d],
                    label: (int d) => '$d',
                    onChanged: (int d) => setState(() => _day = d),
                  ),
                ),
                const SizedBox(width: AppSizes.sm),
                Expanded(
                  flex: 6,
                  child: _dropdown(
                    value: _month,
                    items: <int>[for (int m = 1; m <= 12; m++) m],
                    label: (int m) => _monthName(m, arabic),
                    onChanged: _setMonth,
                  ),
                ),
                const SizedBox(width: AppSizes.sm),
                Expanded(
                  flex: 5,
                  child: _dropdown(
                    value: _year,
                    items: years,
                    label: (int y) => '$y',
                    onChanged: _setYear,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSizes.xl),
            AuthButton(
              label: l10n.profileSave,
              onPressed: () => Navigator.of(
                context,
              ).pop(DateTime(_year, _month, _day)),
            ),
          ],
        ),
      ),
    );
  }
}
