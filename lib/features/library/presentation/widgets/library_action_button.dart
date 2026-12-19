import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import '../../../../core/domain/manga.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/domain/source_ref.dart';

import '../../../../core/utils/app_haptics.dart';
import '../../../account/application/account_providers.dart';
import '../../../account/presentation/widgets/guest_library_prompt.dart';
import '../../domain/library_entry.dart';
import '../../application/library_providers.dart';
import '../library_actions.dart';

/// Circular library toggle.
///
/// When the manga is not saved it opens the section menu. When it is saved
/// it removes the manga right away.
class LibraryActionButton extends ConsumerStatefulWidget {
  const LibraryActionButton({
    required this.mangaId,
    required this.idleIcon,
    required this.savedIcon,
    this.sourceId = '',
    this.snapshot,
    this.size = 48,
    super.key,
  });

  final String mangaId;

  /// The source that owns the work. Empty means the active source.
  final String sourceId;

  /// The card data saved with the library entry.
  final Manga? snapshot;
  final IconData idleIcon;
  final IconData savedIcon;
  final double size;

  @override
  ConsumerState<LibraryActionButton> createState() =>
      _LibraryActionButtonState();
}

class _LibraryActionButtonState extends ConsumerState<LibraryActionButton> {
  final GlobalKey _key = GlobalKey();

  Rect? _anchor() {
    final RenderBox? box = _key.currentContext?.findRenderObject() as RenderBox?;
    if (box == null) return null;
    return box.localToGlobal(Offset.zero) & box.size;
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final String sourceId = widget.sourceId;
    final Manga work =
        widget.snapshot ??
        Manga(
          id: widget.mangaId,
          sourceId: sourceId,
          title: '',
          coverUrl: '',
          genres: const <String>[],
          latestChapter: 0,
          updatedAt: null,
          isNew: false,
          description: '',
          releaseYear: null,
          rating: 0,
          status: null,
        );
    final String key = mangaKey(sourceId, widget.mangaId);
    final bool saved = ref.watch(
      libraryProvider.select(
        (Map<String, LibraryEntry> entries) => entries.containsKey(key),
      ),
    );

    return Semantics(
      button: true,
      toggled: saved,
      label: saved ? context.l10n.inLibrary : context.l10n.addToLibrary,
      child: Material(
        key: _key,
        color: scheme.onSurface.withValues(alpha: 0.08),
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () async {
            AppHaptics.tap();
            if (!ref.read(canUseLibraryProvider)) {
              await showGuestLibraryPrompt(context);
              return;
            }
            if (saved) {
              removeMangaFromLibrary(
                context: context,
                ref: ref,
                manga: work,
              );
              return;
            }
            final Rect? anchor = _anchor();
            if (anchor == null) return;
            await showLibrarySectionMenu(
              context: context,
              ref: ref,
              manga: work,
              anchor: anchor,
            );
          },
          child: SizedBox(
            width: widget.size,
            height: widget.size,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              transitionBuilder: (Widget child, Animation<double> animation) {
                return ScaleTransition(scale: animation, child: child);
              },
              child: Icon(
                saved ? widget.savedIcon : widget.idleIcon,
                key: ValueKey<bool>(saved),
                size: 20,
                color: saved ? scheme.primary : scheme.onSurface,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
