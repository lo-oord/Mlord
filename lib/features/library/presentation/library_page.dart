import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../core/l10n/l10n.dart';

import '../../../core/constants/app_sizes.dart';
import '../../../core/domain/manga.dart';
import '../../../core/domain/source_ref.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/app_haptics.dart';
import '../../../core/utils/size_format.dart';
import '../../../core/widgets/app_popup_menu.dart';
import '../../../core/widgets/app_toast.dart';
import '../../account/application/account_providers.dart';
import '../../account/presentation/widgets/guest_library_prompt.dart';
import '../../downloads/application/downloads_providers.dart';
import '../../downloads/domain/download_models.dart';
import '../application/library_providers.dart';
import '../domain/library_section.dart';
import 'library_sort.dart';
import 'widgets/library_section_view.dart';
import 'widgets/downloaded_library_view.dart';
import 'widgets/library_tabs.dart';

class LibraryPage extends ConsumerStatefulWidget {
  const LibraryPage({super.key});

  @override
  ConsumerState<LibraryPage> createState() => _LibraryPageState();
}

class _LibraryPageState extends ConsumerState<LibraryPage> {
  final TextEditingController _searchController = TextEditingController();
  final PageController _pageController = PageController();
  final GlobalKey _sortKey = GlobalKey();

  bool _searching = false;
  int _index = 0;
  LibrarySort _sort = LibrarySort.added;

  /// Selected saved works, keyed by composite `sourceId|mangaId`.
  final Set<String> _selectedSaved = <String>{};

  int get _savedIndex => LibrarySection.values.length;
  bool get _savedSelecting => _index == _savedIndex && _selectedSaved.isNotEmpty;

  @override
  void dispose() {
    _searchController.dispose();
    _pageController.dispose();
    super.dispose();
  }

  void _closeSearch() {
    FocusScope.of(context).unfocus();
    _searchController.clear();
    setState(() => _searching = false);
  }

  void _clearSavedSelection() {
    if (_selectedSaved.isEmpty) return;
    setState(_selectedSaved.clear);
  }

  void _selectTab(int index) {
    setState(() {
      _index = index;
      if (index != _savedIndex) _selectedSaved.clear();
    });
    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
    );
  }

  void _onPageChanged(int index) {
    setState(() {
      _index = index;
      if (index != _savedIndex) _selectedSaved.clear();
    });
  }

  Future<void> _openSort() async {
    final RenderBox? box =
        _sortKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null) return;
    final Rect anchor = box.localToGlobal(Offset.zero) & box.size;
    await showAppPopupMenu(
      context: context,
      anchor: anchor,
      title: context.l10n.librarySort,
      actions: <AppPopupAction>[
        for (final LibrarySort sort in LibrarySort.values)
          AppPopupAction(
            label: sort.label(context.l10n),
            icon: sort == _sort ? PhosphorIconsRegular.check : sort.icon,
            onSelected: () => setState(() => _sort = sort),
          ),
      ],
    );
  }

  void _openSaved(DownloadedManga manga) {
    final MangaRef work = MangaRef.fromKey(manga.mangaId);
    context.push(
      AppRoutes.mangaDetail(work.mangaId, source: work.sourceId) +
          (work.sourceId.isEmpty ? '?downloaded=1' : '&downloaded=1'),
    );
  }

  void _onSavedTap(DownloadedManga manga) {
    if (_selectedSaved.isEmpty) {
      _openSaved(manga);
      return;
    }
    AppHaptics.tap();
    setState(() {
      if (!_selectedSaved.remove(manga.mangaId)) {
        _selectedSaved.add(manga.mangaId);
      }
    });
  }

  void _onSavedLongPress(DownloadedManga manga) {
    // MangaListTile already plays the medium haptic for the long press.
    setState(() {
      if (_searching) {
        FocusScope.of(context).unfocus();
        _searching = false;
      }
      _searchController.clear();
      _selectedSaved.add(manga.mangaId);
    });
  }

  void _toggleSavedAll() {
    final List<String> keys = ref
        .read(downloadedMangasProvider)
        .map((DownloadedManga manga) => manga.mangaId)
        .toList(growable: false);
    setState(() {
      if (_selectedSaved.length >= keys.length) {
        _selectedSaved.clear();
      } else {
        _selectedSaved
          ..clear()
          ..addAll(keys);
      }
      if (_selectedSaved.isEmpty) _searching = false;
    });
  }

  Future<void> _deleteSavedSelected() async {
    final Set<String> targets = <String>{..._selectedSaved};
    if (targets.isEmpty) return;
    final List<DownloadedManga> all = ref.read(downloadedMangasProvider);
    int count = 0;
    int totalBytes = 0;
    for (final DownloadedManga manga in all) {
      if (!targets.contains(manga.mangaId)) continue;
      count++;
      totalBytes += manga.bytes;
    }
    if (count == 0) {
      _clearSavedSelection();
      return;
    }
    final AppLocalizations l10n = context.l10n;
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        title: Text(l10n.downloadsDeleteSelectedTitle(count)),
        content: Text(
          l10n.downloadsDeleteSelectedMessage(
            formatBytes(context, totalBytes),
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.delete),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    ref
        .read(chapterDownloadOverridesProvider.notifier)
        .removeWhere(((String, double) key) => targets.contains(key.$1));
    setState(_selectedSaved.clear);
    await ref.read(downloadManagerProvider).deleteMangas(targets);
    if (!mounted) return;
    AppToast.success(context, l10n.downloadsDeleted);
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final AppLocalizations l10n = context.l10n;
    if (!ref.watch(canUseLibraryProvider)) {
      return Scaffold(
        body: SafeArea(
          bottom: false,
          child: Column(
            children: <Widget>[
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(
                  AppSizes.pageHorizontalPadding,
                  AppSizes.lg,
                  AppSizes.sm,
                  0,
                ),
                child: SizedBox(
                  height: 52,
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Text(
                      l10n.tabLibrary,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.display.copyWith(
                        color: scheme.onSurface,
                      ),
                    ),
                  ),
                ),
              ),
              const Expanded(child: GuestLibraryEmptyView()),
            ],
          ),
        ),
      );
    }
    ref.watch(libraryHydrationProvider);
    final Map<LibrarySection, List<Manga>> sections = ref.watch(
      librarySectionsProvider,
    );
    final int savedCount = ref.watch(downloadedMangasProvider).length;
    final Map<LibrarySection, int> counts = <LibrarySection, int>{
      for (final LibrarySection section in LibrarySection.values)
        section: sections[section]?.length ?? 0,
    };
    final bool savedSelecting = _savedSelecting;

    return PopScope(
      canPop: !savedSelecting,
      onPopInvokedWithResult: (bool didPop, Object? result) {
        if (!didPop && savedSelecting) _clearSavedSelection();
      },
      child: Scaffold(
        body: Stack(
          children: <Widget>[
            SafeArea(
              bottom: false,
              child: Column(
                children: <Widget>[
                  Padding(
                    padding: const EdgeInsetsDirectional.fromSTEB(
                      AppSizes.pageHorizontalPadding,
                      AppSizes.lg,
                      AppSizes.sm,
                      0,
                    ),
                    child: SizedBox(
                      height: 52,
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 260),
                        switchInCurve: Curves.easeOutCubic,
                        switchOutCurve: Curves.easeIn,
                        child: savedSelecting
                            ? Row(
                                key: const ValueKey<String>('selection'),
                                children: <Widget>[
                                  IconButton(
                                    onPressed: _clearSavedSelection,
                                    tooltip: l10n.detailsCloseSelection,
                                    icon: Icon(
                                      PhosphorIconsRegular.x,
                                      size: 21,
                                      color: scheme.onSurface,
                                    ),
                                  ),
                                  const SizedBox(width: AppSizes.xs),
                                  Expanded(
                                    child: Text(
                                      l10n.detailsSelectedCount(
                                        _selectedSaved.length,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppTextStyles.title.copyWith(
                                        fontSize: 16,
                                        color: scheme.onSurface,
                                      ),
                                    ),
                                  ),
                                  TextButton(
                                    onPressed: _toggleSavedAll,
                                    child: Text(l10n.downloadsSelectAll),
                                  ),
                                ],
                              )
                            : _searching
                            ? _LibrarySearchField(
                                key: const ValueKey<String>('search'),
                                controller: _searchController,
                                onChanged: (_) => setState(() {}),
                                onClose: _closeSearch,
                              )
                            : Row(
                                key: const ValueKey<String>('title'),
                                children: <Widget>[
                                  Flexible(
                                    child: Text(
                                      l10n.tabLibrary,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppTextStyles.display.copyWith(
                                        color: scheme.onSurface,
                                      ),
                                    ),
                                  ),
                                  const Spacer(),
                                  _HeaderIcon(
                                    icon: PhosphorIconsRegular.magnifyingGlass,
                                    label: l10n.librarySearchHint,
                                    onPressed: () =>
                                        setState(() => _searching = true),
                                  ),
                                  _HeaderIcon(
                                    key: _sortKey,
                                    icon: PhosphorIconsRegular.arrowsDownUp,
                                    label: l10n.librarySort,
                                    onPressed: _openSort,
                                  ),
                                  _HeaderIcon(
                                    icon: PhosphorIconsRegular.downloadSimple,
                                    label: l10n.downloadsTitle,
                                    onPressed: () =>
                                        context.push(AppRoutes.downloads),
                                  ),
                                ],
                              ),
                      ),
                    ),
                  ),
                  LibraryTabs(
                    selectedIndex: _index,
                    counts: counts,
                    onSelected: _selectTab,
                    savedCount: savedCount,
                    savedSelected: _index == _savedIndex,
                    onSavedSelected: () => _selectTab(_savedIndex),
                  ),
                  Expanded(
                    child: PageView(
                      controller: _pageController,
                      onPageChanged: _onPageChanged,
                      children: <Widget>[
                        for (final LibrarySection section
                            in LibrarySection.values)
                          LibrarySectionView(
                            section: section,
                            query: _searchController.text,
                            sort: _sort,
                          ),
                        DownloadedLibraryView(
                          query: _searchController.text,
                          selected: _selectedSaved,
                          onTap: _onSavedTap,
                          onLongPress: _onSavedLongPress,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (savedSelecting)
              PositionedDirectional(
                start: AppSizes.lg,
                end: AppSizes.lg,
                bottom:
                    MediaQuery.paddingOf(context).bottom +
                    AppSizes.navBarVisualHeight +
                    AppSizes.navBarBottomMargin,
                child: Center(
                  child: _SavedSelectionBar(onDelete: _deleteSavedSelected),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Small floating bar with the muted warning delete action for saved works.
class _SavedSelectionBar extends StatelessWidget {
  const _SavedSelectionBar({required this.onDelete});

  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final Color warning = scheme.error.withValues(alpha: 0.75);
    final String label = context.l10n.downloadsDeleteSelected;

    return Tooltip(
      message: label,
      child: Semantics(
        button: true,
        label: label,
        child: Container(
          decoration: BoxDecoration(
            color: scheme.surfaceContainerHigh.withValues(alpha: 0.97),
            borderRadius: BorderRadius.circular(AppSizes.radiusPill),
            border: Border.all(
              color: scheme.outlineVariant.withValues(alpha: 0.5),
            ),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: Colors.black.withValues(
                  alpha: scheme.brightness == Brightness.dark ? 0.4 : 0.12,
                ),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSizes.sm,
            vertical: AppSizes.xs,
          ),
          child: InkWell(
            onTap: onDelete,
            borderRadius: BorderRadius.circular(AppSizes.radiusPill),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSizes.md,
                vertical: AppSizes.sm,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Icon(PhosphorIconsRegular.trashSimple, size: 18, color: warning),
                  const SizedBox(height: AppSizes.xs),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.label.copyWith(
                      fontSize: 10.5,
                      color: warning,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _HeaderIcon extends StatelessWidget {
  const _HeaderIcon({
    required this.icon,
    required this.label,
    required this.onPressed,
    super.key,
  });

  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: onPressed,
      tooltip: label,
      icon: Icon(
        icon,
        size: 21,
        color: Theme.of(context).colorScheme.onSurface,
      ),
    );
  }
}

class _LibrarySearchField extends StatelessWidget {
  const _LibrarySearchField({
    required this.controller,
    required this.onChanged,
    required this.onClose,
    super.key,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;

    return Container(
      height: 48,
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHigh.withValues(
          alpha: scheme.brightness == Brightness.dark ? 0.55 : 0.9,
        ),
        borderRadius: BorderRadius.circular(AppSizes.radiusPill),
        border: Border.all(color: scheme.outlineVariant.withValues(alpha: 0.4)),
      ),
      padding: const EdgeInsetsDirectional.only(
        start: AppSizes.lg,
        end: AppSizes.xs,
      ),
      child: Row(
        children: <Widget>[
          Icon(
            PhosphorIconsRegular.magnifyingGlass,
            size: 18,
            color: scheme.onSurfaceVariant,
          ),
          const SizedBox(width: AppSizes.md),
          Expanded(
            child: TextField(
              controller: controller,
              autofocus: true,
              onChanged: onChanged,
              style: AppTextStyles.body.copyWith(
                fontSize: 14,
                color: scheme.onSurface,
              ),
              decoration: InputDecoration(
                isDense: true,
                border: InputBorder.none,
                hintText: context.l10n.librarySearchHint,
                hintStyle: AppTextStyles.body.copyWith(
                  fontSize: 14,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
          IconButton(
            onPressed: onClose,
            icon: Icon(
              PhosphorIconsRegular.x,
              size: 18,
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
