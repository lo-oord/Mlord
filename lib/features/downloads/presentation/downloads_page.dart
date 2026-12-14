import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../core/constants/app_sizes.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/app_state_view.dart';
import '../../../core/widgets/app_toast.dart';
import '../../../core/widgets/sub_page_header.dart';
import '../application/downloads_providers.dart';
import '../domain/download_task.dart';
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
    ref.read(downloadsProvider.notifier).clearCompleted();
    AppToast.success(context, context.l10n.downloadsCleared);
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final AppLocalizations l10n = context.l10n;
    final List<DownloadTask> active = ref.watch(activeDownloadsProvider);
    final List<DownloadTask> completed =
        ref.watch(completedDownloadsProvider);

    return Scaffold(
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
                  _TaskList(
                    tasks: active,
                    emptyTitle: l10n.downloadsEmptyActiveTitle,
                    emptyDescription: l10n.downloadsEmptyActiveDescription,
                  ),
                  _TaskList(
                    tasks: completed,
                    emptyTitle: l10n.downloadsEmptyCompletedTitle,
                    emptyDescription: l10n.downloadsEmptyCompletedDescription,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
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
            alignment:
                index == 0 ? AlignmentDirectional.centerStart : AlignmentDirectional.centerEnd,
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

class _TaskList extends ConsumerWidget {
  const _TaskList({
    required this.tasks,
    required this.emptyTitle,
    required this.emptyDescription,
  });

  final List<DownloadTask> tasks;
  final String emptyTitle;
  final String emptyDescription;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (tasks.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSizes.xxl),
          child: AppStateView(
            icon: PhosphorIconsRegular.downloadSimple,
            title: emptyTitle,
            description: emptyDescription,
          ),
        ),
      );
    }

    final DownloadsNotifier notifier = ref.read(downloadsProvider.notifier);

    return ListView.builder(
      physics: const ClampingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(
        AppSizes.pageHorizontalPadding,
        AppSizes.xs,
        AppSizes.pageHorizontalPadding,
        AppSizes.xxl,
      ),
      itemCount: tasks.length,
      itemBuilder: (BuildContext context, int index) {
        final DownloadTask task = tasks[index];
        return DownloadTaskCard(
          key: ValueKey<String>(task.id),
          task: task,
          onPause: () => notifier.pause(task.id),
          onResume: () => notifier.resume(task.id),
          onCancel: () => notifier.cancel(task.id),
        );
      },
    );
  }
}
