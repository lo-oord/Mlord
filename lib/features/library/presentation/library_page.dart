import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../core/l10n/l10n.dart';

import '../../../core/constants/app_sizes.dart';
import '../../../core/domain/manga.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/app_popup_menu.dart';
import '../../downloads/application/downloads_providers.dart';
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

  void _selectTab(int index) {
    setState(() => _index = index);
    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
    );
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

  @override
  Widget build(BuildContext context) {
    ref.watch(libraryHydrationProvider);
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final Map<LibrarySection, List<Manga>> sections = ref.watch(
      librarySectionsProvider,
    );
    final int savedCount = ref.watch(downloadedMangasProvider).length;
    final Map<LibrarySection, int> counts = <LibrarySection, int>{
      for (final LibrarySection section in LibrarySection.values)
        section: sections[section]?.length ?? 0,
    };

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
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 260),
                  switchInCurve: Curves.easeOutCubic,
                  switchOutCurve: Curves.easeIn,
                  child: _searching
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
                                context.l10n.tabLibrary,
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
                              label: context.l10n.librarySearchHint,
                              onPressed: () =>
                                  setState(() => _searching = true),
                            ),
                            _HeaderIcon(
                              key: _sortKey,
                              icon: PhosphorIconsRegular.arrowsDownUp,
                              label: context.l10n.librarySort,
                              onPressed: _openSort,
                            ),
                            _HeaderIcon(
                              icon: PhosphorIconsRegular.downloadSimple,
                              label: context.l10n.downloadsTitle,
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
              savedSelected: _index == LibrarySection.values.length,
              onSavedSelected: () => _selectTab(LibrarySection.values.length),
            ),
            Expanded(
              child: PageView(
                controller: _pageController,
                onPageChanged: (int index) => setState(() => _index = index),
                children: <Widget>[
                  for (final LibrarySection section in LibrarySection.values)
                    LibrarySectionView(
                      section: section,
                      query: _searchController.text,
                      sort: _sort,
                    ),
                  DownloadedLibraryView(query: _searchController.text),
                ],
              ),
            ),
          ],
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
