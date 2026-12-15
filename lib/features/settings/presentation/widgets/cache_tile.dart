import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/snackbars.dart';
import '../../../latest/application/manga_meta_providers.dart';
import '../../../reader/application/reader_aspect_cache.dart';
import '../../application/cache_providers.dart';
import 'settings_tile.dart';

class CacheTile extends ConsumerStatefulWidget {
  const CacheTile({super.key});

  @override
  ConsumerState<CacheTile> createState() => _CacheTileState();
}

class _CacheTileState extends ConsumerState<CacheTile> {
  bool _clearing = false;

  String _sizeLabel(BuildContext context, int bytes) {
    final MaterialLocalizations material = MaterialLocalizations.of(context);
    final int whole = bytes ~/ (1024 * 1024);
    final int tenth = ((bytes % (1024 * 1024)) * 10) ~/ (1024 * 1024);
    final String value =
        '${material.formatDecimal(whole)}.${material.formatDecimal(tenth)}';
    return context.l10n.settingsCacheSize(value);
  }

  Future<void> _confirmClear() async {
    final AppLocalizations l10n = context.l10n;
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        final ColorScheme scheme = Theme.of(dialogContext).colorScheme;
        return AlertDialog(
          title: Text(l10n.settingsClearCacheTitle),
          content: Text(
            l10n.settingsClearCacheMessage,
            style: AppTextStyles.body.copyWith(color: scheme.onSurfaceVariant),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(l10n.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(l10n.settingsClear),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    setState(() => _clearing = true);
    await ref.read(cacheMaintenanceProvider).clearAll();
    await ref.read(mangaMetaStoreProvider).clear();
    await ref.read(readerAspectCacheProvider).clear();
    PaintingBinding.instance.imageCache
      ..clear()
      ..clearLiveImages();
    if (!mounted) return;
    ref.invalidate(cacheSizeProvider);
    setState(() => _clearing = false);
    showMessageSnackBar(context, context.l10n.settingsCacheCleared);
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final AsyncValue<int> size = ref.watch(cacheSizeProvider);

    return SettingsTile(
      icon: PhosphorIconsRegular.trashSimple,
      title: context.l10n.settingsClearCache,
      onTap: _clearing ? null : _confirmClear,
      trailing: _clearing
          ? const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              child: Text(
                size.maybeWhen(
                  data: (int bytes) => _sizeLabel(context, bytes),
                  orElse: () => '—',
                ),
                key: ValueKey<String>(size.value?.toString() ?? 'loading'),
                style: AppTextStyles.label.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
    );
  }
}
