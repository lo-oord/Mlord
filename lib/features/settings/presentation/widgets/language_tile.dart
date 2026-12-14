import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/app_popup_menu.dart';
import '../../application/settings_providers.dart';
import 'settings_tile.dart';

class LanguageTile extends ConsumerStatefulWidget {
  const LanguageTile({super.key});

  @override
  ConsumerState<LanguageTile> createState() => _LanguageTileState();
}

class _LanguageTileState extends ConsumerState<LanguageTile> {
  final GlobalKey _anchorKey = GlobalKey();

  void _openMenu() {
    final BuildContext? anchorContext = _anchorKey.currentContext;
    final RenderBox? box = anchorContext?.findRenderObject() as RenderBox?;
    if (box == null) return;

    final AppLocalizations l10n = context.l10n;
    final String current = ref.read(settingsProvider).languageCode;
    final Rect anchor = box.localToGlobal(Offset.zero) & box.size;

    showAppPopupMenu(
      context: context,
      anchor: anchor,
      title: l10n.settingsLanguage,
      actions: <AppPopupAction>[
        _languageAction(l10n.settingsLanguageArabic, 'ar', current),
        _languageAction(l10n.settingsLanguageEnglish, 'en', current),
      ],
    );
  }

  AppPopupAction _languageAction(String label, String code, String current) {
    final bool selected = code == current;
    return AppPopupAction(
      label: label,
      icon: selected
          ? PhosphorIconsRegular.check
          : PhosphorIconsRegular.translate,
      onSelected: () =>
          ref.read(settingsProvider.notifier).setLanguage(code),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final AppLocalizations l10n = context.l10n;
    final String code = ref.watch(settingsProvider).languageCode;

    return KeyedSubtree(
      key: _anchorKey,
      child: SettingsTile(
        icon: PhosphorIconsRegular.translate,
        title: l10n.settingsLanguage,
        trailing: Text(
          code == 'ar'
              ? l10n.settingsLanguageArabic
              : l10n.settingsLanguageEnglish,
          style: AppTextStyles.label.copyWith(color: scheme.onSurfaceVariant),
        ),
        onTap: _openMenu,
      ),
    );
  }
}
