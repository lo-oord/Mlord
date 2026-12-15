import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../../core/constants/app_sizes.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../manga_details/domain/manga_chapter.dart';

/// Opens the floating download options anchored to the chapters header.
Future<void> showDownloadOptions({
  required BuildContext context,
  required Rect anchor,
  required List<MangaChapter> chapters,
  required Set<double> saved,
  required Set<double> read,
  required Set<double> busy,
  required Future<void> Function(List<MangaChapter> chapters) onStart,
}) async {
  final OverlayState overlay = Overlay.of(context, rootOverlay: true);
  final Completer<void> done = Completer<void>();
  late final OverlayEntry entry;
  entry = OverlayEntry(
    builder: (BuildContext overlayContext) => _DownloadOptionsLayer(
      anchor: anchor,
      chapters: chapters,
      saved: saved,
      read: read,
      busy: busy,
      onStart: onStart,
      onClosed: () {
        if (entry.mounted) entry.remove();
        if (!done.isCompleted) done.complete();
      },
    ),
  );
  overlay.insert(entry);
  await done.future;
}

class _DownloadOptionsLayer extends StatefulWidget {
  const _DownloadOptionsLayer({
    required this.anchor,
    required this.chapters,
    required this.saved,
    required this.read,
    required this.busy,
    required this.onStart,
    required this.onClosed,
  });

  final Rect anchor;
  final List<MangaChapter> chapters;
  final Set<double> saved;
  final Set<double> read;
  final Set<double> busy;
  final Future<void> Function(List<MangaChapter> chapters) onStart;
  final VoidCallback onClosed;

  @override
  State<_DownloadOptionsLayer> createState() => _DownloadOptionsLayerState();
}

class _DownloadOptionsLayerState extends State<_DownloadOptionsLayer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 190),
  )..forward();

  late final Animation<double> _curve = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeOutCubic,
    reverseCurve: Curves.easeInCubic,
  );

  final TextEditingController _from = TextEditingController();
  final TextEditingController _to = TextEditingController();
  bool _range = false;
  String? _confirmingAction;
  int _confirmingCount = 0;
  bool _closing = false;

  @override
  void initState() {
    super.initState();
    final List<double> numbers = _numbers();
    if (numbers.isNotEmpty) {
      _from.text = _format(numbers.first);
      _to.text = _format(numbers.last);
    }
    _from.addListener(_refresh);
    _to.addListener(_refresh);
  }

  @override
  void dispose() {
    _from.dispose();
    _to.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _refresh() {
    if (!mounted) return;
    setState(() {
      _confirmingAction = null;
      _confirmingCount = 0;
    });
  }

  List<double> _numbers() => <double>[
    for (final MangaChapter chapter in widget.chapters) chapter.number,
  ]..sort();

  String _format(double value) => value == value.roundToDouble()
      ? value.toInt().toString()
      : value.toString();

  bool _isPending(double number) =>
      !widget.saved.contains(number) && !widget.busy.contains(number);

  List<MangaChapter> _allPending() => widget.chapters
      .where((MangaChapter chapter) => _isPending(chapter.number))
      .toList(growable: false);

  List<MangaChapter> _unreadPending() => widget.chapters
      .where(
        (MangaChapter chapter) =>
            _isPending(chapter.number) &&
            !widget.read.contains(chapter.number),
      )
      .toList(growable: false);

  ({bool valid, List<MangaChapter> chapters}) _rangeResult() {
    final List<double> numbers = _numbers();
    if (numbers.isEmpty) {
      return (valid: false, chapters: const <MangaChapter>[]);
    }
    final double? from = double.tryParse(_from.text.trim());
    final double? to = double.tryParse(_to.text.trim());
    final double min = numbers.first;
    final double max = numbers.last;
    final bool valid =
        from != null &&
        to != null &&
        from <= to &&
        from >= min &&
        to <= max;
    if (!valid) return (valid: false, chapters: const <MangaChapter>[]);
    final List<MangaChapter> picked = widget.chapters
        .where(
          (MangaChapter chapter) =>
              chapter.number >= from &&
              chapter.number <= to &&
              _isPending(chapter.number),
        )
        .toList(growable: false);
    return (valid: true, chapters: picked);
  }

  Future<void> _close() async {
    if (_closing) return;
    _closing = true;
    await _controller.reverse();
    widget.onClosed();
  }

  Future<void> _start(List<MangaChapter> chapters, String action) async {
    if (chapters.isEmpty || _closing) return;
    if (chapters.length > 50 && _confirmingAction != action) {
      setState(() {
        _confirmingAction = action;
        _confirmingCount = chapters.length;
      });
      return;
    }
    await _close();
    await widget.onStart(chapters);
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final MediaQueryData media = MediaQuery.of(context);
    final AppLocalizations l10n = context.l10n;
    final double width = (media.size.width - AppSizes.xxl).clamp(
      0,
      AppSizes.popupWidth + 40,
    );
    final double safeBottom =
        media.size.height - media.padding.bottom - AppSizes.md;
    final bool below =
        widget.anchor.bottom + AppSizes.sm + 260 < safeBottom;
    final double anchorCenter = widget.anchor.center.dx.clamp(
      width / 2 + AppSizes.md,
      media.size.width - width / 2 - AppSizes.md,
    );
    final double? top = below ? widget.anchor.bottom + AppSizes.xs : null;
    final double? bottom = below
        ? null
        : media.size.height - widget.anchor.top + AppSizes.xs;

    final List<MangaChapter> all = _allPending();
    final List<MangaChapter> unread = _unreadPending();
    final ({bool valid, List<MangaChapter> chapters}) range = _rangeResult();

    return Stack(
      children: <Widget>[
        Positioned.fill(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _close,
            child: FadeTransition(
              opacity: _curve,
              child: ColoredBox(
                color: Colors.black.withValues(alpha: 0.18),
              ),
            ),
          ),
        ),
        Positioned(
          left: anchorCenter - width / 2,
          top: top,
          bottom: bottom,
          width: width,
          child: FadeTransition(
            opacity: _curve,
            child: ScaleTransition(
              alignment: below ? Alignment.topCenter : Alignment.bottomCenter,
              scale: Tween<double>(begin: 0.94, end: 1).animate(_curve),
              child: RepaintBoundary(
                child: Material(
                  color: scheme.surfaceContainerHigh,
                  elevation: 12,
                  shadowColor: Colors.black.withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(AppSizes.radiusLg),
                  clipBehavior: Clip.antiAlias,
                  child: Padding(
                    padding: const EdgeInsets.all(AppSizes.sm),
                    child: AnimatedSize(
                      duration: const Duration(milliseconds: 210),
                      curve: Curves.easeOutCubic,
                      alignment: Alignment.topCenter,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSizes.md,
                              vertical: AppSizes.sm,
                            ),
                            child: Text(
                              l10n.downloadsOptionsTitle,
                              style: AppTextStyles.title.copyWith(
                                fontSize: 14,
                                color: scheme.onSurface,
                              ),
                            ),
                          ),
                          _OptionRow(
                            icon: PhosphorIconsRegular.downloadSimple,
                            label: l10n.downloadsOptionAll,
                            count: all.length,
                            onTap: all.isEmpty
                                ? null
                                : () => _start(all, 'all'),
                          ),
                          _OptionRow(
                            icon: PhosphorIconsRegular.bookOpen,
                            label: l10n.downloadsOptionUnread,
                            count: unread.length,
                            onTap: unread.isEmpty
                                ? null
                                : () => _start(unread, 'unread'),
                          ),
                          _OptionRow(
                            icon: PhosphorIconsRegular.arrowsOutLineVertical,
                            label: l10n.downloadsOptionRange,
                            count: _range ? range.chapters.length : null,
                            active: _range,
                            onTap: () => setState(() {
                              _range = !_range;
                              _confirmingAction = null;
                              _confirmingCount = 0;
                            }),
                          ),
                          if (_range) ...<Widget>[
                            const Divider(height: AppSizes.md),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSizes.md,
                              ),
                              child: Row(
                                children: <Widget>[
                                  Expanded(
                                    child: _RangeField(
                                      label: l10n.downloadsRangeFrom,
                                      controller: _from,
                                    ),
                                  ),
                                  const SizedBox(width: AppSizes.sm),
                                  Expanded(
                                    child: _RangeField(
                                      label: l10n.downloadsRangeTo,
                                      controller: _to,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: AppSizes.xs),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSizes.md,
                              ),
                              child: Text(
                                _numbers().isEmpty
                                    ? l10n.downloadsRangeInvalid
                                    : l10n.downloadsRangeAvailable(
                                        _format(_numbers().first),
                                        _format(_numbers().last),
                                      ),
                                style: AppTextStyles.label.copyWith(
                                  fontSize: 11,
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                            ),
                            const SizedBox(height: AppSizes.xs),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSizes.md,
                              ),
                              child: Text(
                                range.valid
                                    ? l10n.downloadsRangeCount(
                                        '${range.chapters.length}',
                                      )
                                    : l10n.downloadsRangeInvalid,
                                style: AppTextStyles.label.copyWith(
                                  fontSize: 11.5,
                                  color: range.valid
                                      ? scheme.primary
                                      : scheme.error,
                                ),
                              ),
                            ),
                            const SizedBox(height: AppSizes.sm),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSizes.md,
                              ),
                              child: FilledButton(
                                onPressed: range.chapters.isEmpty
                                    ? null
                                    : () => _start(range.chapters, 'range'),
                                child: Text(
                                  _confirmingAction == 'range'
                                      ? l10n.downloadsConfirmMany(
                                          '${range.chapters.length}',
                                        )
                                      : l10n.downloadsRangeStart,
                                ),
                              ),
                            ),
                            const SizedBox(height: AppSizes.xs),
                          ],
                          if (_confirmingAction != null && !_range)
                            Padding(
                              padding: const EdgeInsets.all(AppSizes.md),
                              child: Text(
                                l10n.downloadsConfirmMany('$_confirmingCount'),
                                style: AppTextStyles.label.copyWith(
                                  fontSize: 11.5,
                                  color: scheme.error,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _OptionRow extends StatelessWidget {
  const _OptionRow({
    required this.icon,
    required this.label,
    required this.count,
    required this.onTap,
    this.active = false,
  });

  final IconData icon;
  final String label;
  final int? count;
  final VoidCallback? onTap;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final bool enabled = onTap != null;
    final Color color = enabled
        ? scheme.onSurface
        : scheme.onSurface.withValues(alpha: 0.35);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppSizes.radiusMd),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSizes.md,
          vertical: AppSizes.sm + 2,
        ),
        child: Row(
          children: <Widget>[
            Icon(icon, size: 18, color: active ? scheme.primary : color),
            const SizedBox(width: AppSizes.md),
            Expanded(
              child: Text(
                label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.label.copyWith(
                  fontSize: 13,
                  color: active ? scheme.primary : color,
                ),
              ),
            ),
            if (count != null) ...<Widget>[
              const SizedBox(width: AppSizes.sm),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSizes.xs + 2,
                  vertical: 1,
                ),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(AppSizes.radiusPill),
                ),
                child: Text(
                  '$count',
                  style: AppTextStyles.label.copyWith(
                    fontSize: 10.5,
                    color: enabled
                        ? scheme.onSurfaceVariant
                        : scheme.onSurface.withValues(alpha: 0.35),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _RangeField extends StatelessWidget {
  const _RangeField({required this.label, required this.controller});

  final String label;
  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    return TextField(
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      style: AppTextStyles.label.copyWith(
        fontSize: 13,
        color: scheme.onSurface,
      ),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: AppTextStyles.label.copyWith(
          fontSize: 11,
          color: scheme.onSurfaceVariant,
        ),
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSizes.sm,
          vertical: AppSizes.sm,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppSizes.radiusMd),
        ),
      ),
    );
  }
}
