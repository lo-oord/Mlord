import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../core/constants/app_sizes.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/app_state_view.dart';
import '../../../core/widgets/app_toast.dart';
import '../../../core/widgets/sub_page_header.dart';
import '../../manga_details/application/manga_details_providers.dart';
import '../../manga_details/domain/manga_chapter.dart';
import '../../manga_details/domain/manga_details.dart';
import '../../reader/application/reader_progress_providers.dart';
import '../../reader/domain/reader_progress.dart';
import '../application/notifications_providers.dart';
import '../domain/notification_item.dart';
import 'widgets/notification_tile.dart';

class NotificationsPage extends ConsumerWidget {
  const NotificationsPage({super.key});

  Future<void> _confirmDeleteAll(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final AppLocalizations l10n = context.l10n;
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        title: Text(l10n.notificationsDeleteAllTitle),
        content: Text(l10n.notificationsDeleteAllMessage),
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
    if (confirmed == true) {
      ref.read(notificationsProvider.notifier).clear();
    }
  }

  void _addSample(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = context.l10n;
    ref.read(notificationsProvider.notifier).add(
          NotificationItem(
            id: 'debug-${DateTime.now().microsecondsSinceEpoch}',
            type: NotificationType.system,
            title: l10n.notificationsSampleTitle,
            body: l10n.notificationsSampleBody,
            createdAt: DateTime.now(),
          ),
        );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final AppLocalizations l10n = context.l10n;
    final List<NotificationItem> items = ref.watch(notificationsProvider);
    final int unread = ref.watch(unreadNotificationsProvider);
    final NotificationsNotifier notifier =
        ref.read(notificationsProvider.notifier);

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: <Widget>[
            SubPageHeader(
              title: l10n.notificationsTitle,
              onTitleLongPress:
                  kDebugMode ? () => _addSample(context, ref) : null,
              actions: <Widget>[
                if (items.isNotEmpty) ...<Widget>[
                  IconButton(
                    onPressed: unread == 0
                        ? null
                        : () {
                            notifier.markAllRead();
                            AppToast.success(
                              context,
                              l10n.notificationsMarkedAllRead,
                            );
                          },
                    tooltip: l10n.notificationsMarkAllRead,
                    icon: Icon(
                      PhosphorIconsRegular.checks,
                      color: unread == 0
                          ? scheme.onSurfaceVariant.withValues(alpha: 0.4)
                          : scheme.onSurface,
                    ),
                  ),
                  IconButton(
                    onPressed: () => _confirmDeleteAll(context, ref),
                    tooltip: l10n.notificationsDeleteAll,
                    icon: Icon(
                      PhosphorIconsRegular.trashSimple,
                      color: scheme.onSurface,
                    ),
                  ),
                ],
              ],
            ),
            Expanded(
              child: items.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(AppSizes.xxl),
                        child: AppStateView(
                          icon: PhosphorIconsRegular.bell,
                          title: l10n.notificationsEmptyTitle,
                          description: l10n.notificationsEmptyDescription,
                        ),
                      ),
                    )
                  : _NotificationList(items: items),
            ),
          ],
        ),
      ),
    );
  }
}

class _NotificationList extends ConsumerWidget {
  const _NotificationList({required this.items});

  final List<NotificationItem> items;

  String _groupLabel(
    BuildContext context,
    DateTime createdAt,
    DateTime now,
  ) {
    final AppLocalizations l10n = context.l10n;
    final DateTime day = DateTime(
      createdAt.year,
      createdAt.month,
      createdAt.day,
    );
    final DateTime today = DateTime(now.year, now.month, now.day);
    final int diff = today.difference(day).inDays;
    if (diff <= 0) return l10n.notificationsToday;
    if (diff == 1) return l10n.notificationsYesterday;
    return l10n.notificationsEarlier;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final AppLocalizations l10n = context.l10n;
    final DateTime now = DateTime.now();

    final List<Widget> children = <Widget>[];
    String? currentGroup;

    for (final NotificationItem item in items) {
      final String group = _groupLabel(context, item.createdAt, now);
      if (group != currentGroup) {
        currentGroup = group;
        children.add(
          Padding(
            padding: const EdgeInsetsDirectional.only(
              start: AppSizes.sm,
              top: AppSizes.lg,
              bottom: AppSizes.sm,
            ),
            child: Text(
              group,
              style: AppTextStyles.label.copyWith(
                fontWeight: FontWeight.w600,
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
        );
      }
      children.add(
        Padding(
          padding: const EdgeInsets.only(bottom: AppSizes.sm),
          child: Dismissible(
            key: ValueKey<String>(item.id),
            direction: DismissDirection.endToStart,
            background: Container(
              alignment: AlignmentDirectional.centerEnd,
              padding: const EdgeInsetsDirectional.only(end: AppSizes.xl),
              decoration: BoxDecoration(
                color: scheme.error.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(AppSizes.radiusLg),
              ),
              child: Icon(
                PhosphorIconsRegular.trashSimple,
                color: scheme.error,
              ),
            ),
            onDismissed: (DismissDirection direction) {
              ref.read(notificationsProvider.notifier).remove(item.id);
              AppToast.info(
                context,
                l10n.notificationsDeleted,
                actionLabel: l10n.undo,
                onAction: () =>
                    ref.read(notificationsProvider.notifier).restore(item),
              );
            },
            child: NotificationTile(
              item: item,
              onTap: () {
                if (!item.isRead) {
                  ref
                      .read(notificationsProvider.notifier)
                      .markRead(item.id);
                }
                final String? mangaId = item.mangaId;
                if (item.type == NotificationType.newChapter &&
                    mangaId != null) {
                  context.push(
                    AppRoutes.reader(mangaId, _readerChapter(ref, mangaId)),
                  );
                }
              },
            ),
          ),
        ),
      );
    }

    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(
        AppSizes.pageHorizontalPadding,
        AppSizes.xs,
        AppSizes.pageHorizontalPadding,
        AppSizes.xxl,
      ),
      children: children,
    );
  }
}

/// Chapter the reader opens for a new chapter notification.
int _readerChapter(WidgetRef ref, String mangaId) {
  final ReaderProgress? saved =
      ref.read(readerProgressProvider)[mangaId];
  if (saved != null) return saved.chapter;

  final MangaDetails? details =
      ref.read(mangaDetailsProvider(mangaId)).value;
  final List<MangaChapter> chapters = details?.chapters ?? const <MangaChapter>[];
  if (chapters.isEmpty) return 1;
  return chapters
      .map((MangaChapter chapter) => chapter.number)
      .reduce((int a, int b) => a > b ? a : b);
}
