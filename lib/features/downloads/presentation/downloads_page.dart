import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../core/constants/app_sizes.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/domain/source_ref.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/app_popup_menu.dart';
import '../../../core/widgets/app_state_view.dart';
import '../../../core/widgets/app_toast.dart';
import '../../../core/widgets/sub_page_header.dart';
import '../application/downloads_providers.dart';
import '../domain/download_models.dart';
import 'widgets/download_completed_card.dart';
import 'widgets/download_storage_card.dart';
import 'widgets/download_task_card.dart';

class DownloadsPage extends ConsumerStatefulWidget {
  const DownloadsPage({super.key});

  @override
  ConsumerState<DownloadsPage> createState() => _DownloadsPageState();
}

class _DownloadsPageState extends ConsumerState<DownloadsPage> {
  final PageController _controller = PageController();
  int _index = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _selectTab(int index) {
    setState(() => _index = index);
    _controller.animateToPage(
      index,
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutCubic,
    );
  }

  Future<void> _confirmDeleteCompleted() async {
    final AppLocalizations l10n = context.l10n;
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        title: Text(l10n.downloadsDeleteCompletedTitle),
        content: Text(l10n.downloadsDeleteCompletedMessage),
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
    await ref.read(downloadManagerProvider).deleteAllFinished();
    if (!mounted) return;
    AppToast.success(context, l10n.downloadsCleared);
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final AppLocalizations l10n = context.l10n;
    final List<DownloadJob> active = ref.watch(activeDownloadJobsProvider);
    final List<DownloadedManga> completed = ref.watch(downloadedMangasProvider);

    return PopScope(
      onPopInvokedWithResult: (bool didPop, Object? result) =>
          PopupOverlayController.instance.dismissNow(),
      child: Scaffold(
        body: SafeArea(
          child: Column(
            children: <Widget>[
              SubPageHeader(
                title: l10n.downloadsTitle,
                actions: <Widget>[
                  if (completed.isNotEmpty)
                    IconButton(
                      onPressed: _confirmDeleteCompleted,
                      tooltip: l10n.downloadsDeleteCompleted,
                      icon: Icon(
                        PhosphorIconsRegular.trashSimple,
                        color: scheme.onSurface,
                      ),
                    ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSizes.pageHorizontalPadding,
                ),
                child: const DownloadStorageCard(),
              ),
              const SizedBox(height: AppSizes.lg),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSizes.pageHorizontalPadding,
                ),
                child: _DownloadsTabs(
                  index: _index,
                  labels: <String>[
                    l10n.downloadsTabActive,
                    l10n.downloadsTabCompleted,
                  ],
                  onSelected: _selectTab,
                ),
              ),
              const SizedBox(height: AppSizes.md),
              Expanded(
                child: PageView(
                  controller: _controller,
                  onPageChanged: (int index) => setState(() => _index = index),
                  children: <Widget>[
                    _ActiveList(jobs: active),
                    _CompletedList(items: completed),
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

class _ActiveList extends StatelessWidget {
  const _ActiveList({required this.jobs});

  final List<DownloadJob> jobs;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    if (jobs.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSizes.xxl),
          child: AppStateView(
            icon: PhosphorIconsRegular.downloadSimple,
            title: l10n.downloadsEmptyActiveTitle,
            description: l10n.downloadsEmptyActiveDescription,
          ),
        ),
      );
    }

    return ListView.builder(
      physics: const ClampingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(
        AppSizes.pageHorizontalPadding,
        AppSizes.xs,
        AppSizes.pageHorizontalPadding,
        AppSizes.pageBottomInset,
      ),
      itemCount: jobs.length,
      itemBuilder: (BuildContext context, int index) {
        final DownloadJob job = jobs[index];
        return DownloadTaskCard(key: ValueKey<String>(job.id), job: job);
      },
    );
  }
}

class _CompletedList extends StatelessWidget {
  const _CompletedList({required this.items});

  final List<DownloadedManga> items;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    if (items.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSizes.xxl),
          child: AppStateView(
            icon: PhosphorIconsRegular.checkCircle,
            title: l10n.downloadsEmptyCompletedTitle,
            description: l10n.downloadsEmptyCompletedDescription,
          ),
        ),
      );
    }

    return ListView.builder(
      physics: const ClampingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(
        AppSizes.pageHorizontalPadding,
        AppSizes.xs,
        AppSizes.pageHorizontalPadding,
        AppSizes.pageBottomInset,
      ),
      itemCount: items.length,
      itemBuilder: (BuildContext context, int index) {
        final DownloadedManga manga = items[index];
        return DownloadCompletedCard(
          key: ValueKey<String>(manga.mangaId),
          manga: manga,
          onTap: () {
            final MangaRef work = MangaRef.fromKey(manga.mangaId);
            context.push(
              AppRoutes.mangaDetail(work.mangaId, source: work.sourceId) +
                  (work.sourceId.isEmpty ? '?downloaded=1' : '&downloaded=1'),
            );
          },
        );
      },
    );
  }
}

class _DownloadsTabs extends StatelessWidget {
  const _DownloadsTabs({
    required this.index,
    required this.labels,
    required this.onSelected,
  });

  final int index;
  final List<String> labels;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(AppSizes.radiusPill),
      ),
      child: SizedBox(
        height: 42,
        child: Stack(
          children: <Widget>[
            AnimatedAlign(
              duration: const Duration(milliseconds: 240),
              curve: Curves.easeOutCubic,
              alignment: index == 0
                  ? AlignmentDirectional.centerStart
                  : AlignmentDirectional.centerEnd,
              child: FractionallySizedBox(
                widthFactor: 1 / labels.length,
                heightFactor: 1,
                child: Container(
                  decoration: BoxDecoration(
                    color: scheme.surface,
                    borderRadius: BorderRadius.circular(AppSizes.radiusPill),
                    border: Border.all(color: scheme.outlineVariant),
                  ),
                ),
              ),
            ),
            Row(
              children: <Widget>[
                for (int i = 0; i < labels.length; i++)
                  Expanded(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => onSelected(i),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 9),
                        child: Text(
                          labels[i],
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.label.copyWith(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: i == index
                                ? scheme.primary
                                : scheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
