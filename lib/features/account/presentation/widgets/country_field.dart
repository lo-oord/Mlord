import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../../core/constants/app_sizes.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../application/countries.dart';
import 'auth_widgets.dart';

/// Opens the searchable country list and returns the picked country.
Future<CountryInfo?> showCountryPicker(BuildContext context) {
  final String languageCode = Localizations.localeOf(context).languageCode;
  return showModalBottomSheet<CountryInfo>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Theme.of(context).colorScheme.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(AppSizes.radiusXl),
      ),
    ),
    builder: (BuildContext sheetContext) =>
        _CountrySheet(languageCode: languageCode),
  );
}

/// Tap field that opens a searchable country list with flags.
class CountryField extends StatelessWidget {
  const CountryField({
    required this.value,
    required this.onChanged,
    this.enabled = true,
    this.label,
    super.key,
  });

  /// ISO 3166-1 alpha-2 code.
  final String? value;
  final ValueChanged<String?> onChanged;
  final bool enabled;
  final String? label;

  Future<void> _pick(BuildContext context) async {
    final CountryInfo? picked = await showCountryPicker(context);
    if (picked != null) onChanged(picked.code);
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final String languageCode = Localizations.localeOf(context).languageCode;
    final CountryInfo? selected = countryByCode(value);
    final String text = selected == null
        ? l10n.profileGenderUnset
        : '${selected.flag}  ${selected.nameFor(languageCode)}';

    return Semantics(
      button: true,
      enabled: enabled,
      label: label ?? l10n.authCountry,
      child: InkWell(
        onTap: enabled ? () => _pick(context) : null,
        borderRadius: BorderRadius.circular(AppSizes.radiusMd),
        child: InputDecorator(
          isEmpty: false,
          decoration: authInputDecoration(
            context,
            label: label ?? l10n.authCountry,
            prefixIcon: const Icon(
              PhosphorIconsRegular.globe,
              size: 20,
            ),
          ),
          child: Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  text,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.body.copyWith(
                    color: selected == null
                        ? scheme.onSurfaceVariant.withValues(alpha: 0.65)
                        : scheme.onSurface,
                  ),
                ),
              ),
              if (selected != null && enabled)
                GestureDetector(
                  onTap: () => onChanged(null),
                  behavior: HitTestBehavior.opaque,
                  child: Icon(
                    PhosphorIconsRegular.xCircle,
                    size: 18,
                    color: scheme.onSurfaceVariant,
                  ),
                )
              else
                Icon(
                  PhosphorIconsRegular.caretDown,
                  size: 16,
                  color: scheme.onSurfaceVariant,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CountrySheet extends StatefulWidget {
  const _CountrySheet({required this.languageCode});

  final String languageCode;

  @override
  State<_CountrySheet> createState() => _CountrySheetState();
}

class _CountrySheetState extends State<_CountrySheet> {
  final TextEditingController _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final AppLocalizations l10n = context.l10n;
    final String query = _search.text;
    final List<CountryInfo> results = searchCountries(
      query,
      languageCode: widget.languageCode,
    );
    final List<CountryInfo> popular = <CountryInfo>[
      for (final String code in popularCountryCodes)
        if (countryByCode(code) != null) countryByCode(code)!,
    ];
    final bool showPopular = query.trim().isEmpty;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SizedBox(
          height: MediaQuery.sizeOf(context).height * 0.72,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSizes.xl,
                  AppSizes.lg,
                  AppSizes.xl,
                  AppSizes.sm,
                ),
                child: Text(
                  l10n.authCountry,
                  style: AppTextStyles.title.copyWith(color: scheme.onSurface),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSizes.xl,
                ),
                child: TextField(
                  controller: _search,
                  autofocus: true,
                  onChanged: (_) => setState(() {}),
                  style: AppTextStyles.body.copyWith(color: scheme.onSurface),
                  decoration: InputDecoration(
                    hintText: l10n.authCountrySearch,
                    prefixIcon: const Icon(
                      PhosphorIconsRegular.magnifyingGlass,
                      size: 18,
                    ),
                    suffixIcon: query.isEmpty
                        ? null
                        : IconButton(
                            tooltip: l10n.authCountryClear,
                            onPressed: () {
                              _search.clear();
                              setState(() {});
                            },
                            icon: const Icon(
                              PhosphorIconsRegular.x,
                              size: 18,
                            ),
                          ),
                    filled: true,
                    fillColor: scheme.surfaceContainerHigh,
                    isDense: true,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppSizes.radiusPill),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppSizes.sm),
              Expanded(
                child: results.isEmpty
                    ? Center(
                        child: Text(
                          l10n.authNoResults,
                          style: AppTextStyles.body.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      )
                    : ListView(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSizes.md,
                          vertical: AppSizes.xs,
                        ),
                        children: <Widget>[
                          if (showPopular) ...<Widget>[
                            Wrap(
                              spacing: AppSizes.sm,
                              runSpacing: AppSizes.sm,
                              children: <Widget>[
                                for (final CountryInfo country in popular)
                                  ActionChip(
                                    label: Text(
                                      '${country.flag} ${country.nameFor(widget.languageCode)}',
                                      style: AppTextStyles.label.copyWith(
                                        fontSize: 12.5,
                                        color: scheme.onSurface,
                                      ),
                                    ),
                                    backgroundColor: scheme.surfaceContainerHigh,
                                    side: BorderSide(
                                      color: scheme.outlineVariant,
                                    ),
                                    onPressed: () =>
                                        Navigator.of(context).pop(country),
                                  ),
                              ],
                            ),
                            const SizedBox(height: AppSizes.sm),
                          ],
                          for (final CountryInfo country in results)
                            ListTile(
                              dense: true,
                              leading: Text(
                                country.flag,
                                style: const TextStyle(fontSize: 22),
                              ),
                              title: Text(
                                country.nameFor(widget.languageCode),
                                style: AppTextStyles.body.copyWith(
                                  color: scheme.onSurface,
                                ),
                              ),
                              onTap: () =>
                                  Navigator.of(context).pop(country),
                            ),
                        ],
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
