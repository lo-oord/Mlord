import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/utils/app_haptics.dart';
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
    this.size = 48,
    super.key,
  });

  final String mangaId;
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
    final bool saved =
        ref.watch(libraryProvider.select((Map<String, LibraryEntry> entries) {
      return entries.containsKey(widget.mangaId);
    }));

    return Semantics(
      button: true,
      toggled: saved,
      label: saved ? AppStrings.inLibrary : AppStrings.addToLibrary,
      child: Material(
        key: _key,
        color: scheme.onSurface.withValues(alpha: 0.08),
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () async {
            AppHaptics.tap();
            if (saved) {
              removeMangaFromLibrary(
                context: context,
                ref: ref,
                mangaId: widget.mangaId,
              );
              return;
            }
            final Rect? anchor = _anchor();
            if (anchor == null) return;
            await showLibrarySectionMenu(
              context: context,
              ref: ref,
              mangaId: widget.mangaId,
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
