import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../account/application/account_providers.dart';
import '../../application/library_providers.dart';

/// Small bookmark marker shown on covers of works saved in the library.
///
/// It watches only the membership of its own key, so adding or removing one
/// work rebuilds just the affected badge.
class LibraryBadge extends ConsumerWidget {
  const LibraryBadge({required this.workKey, this.visible = true, super.key});

  final String workKey;
  final bool visible;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!visible || workKey.isEmpty) return const SizedBox.shrink();
    if (!ref.watch(canUseLibraryProvider)) return const SizedBox.shrink();
    final bool saved = ref.watch(
      libraryKeysProvider.select((Set<String> keys) => keys.contains(workKey)),
    );
    return IgnorePointer(
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 180),
        switchInCurve: Curves.easeOutBack,
        switchOutCurve: Curves.easeIn,
        transitionBuilder: (Widget child, Animation<double> animation) {
          return FadeTransition(
            opacity: animation,
            child: ScaleTransition(scale: animation, child: child),
          );
        },
        child: saved
            ? Container(
                key: const ValueKey<String>('library-badge'),
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.55),
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: const Icon(
                  PhosphorIconsFill.bookmarkSimple,
                  size: 13,
                  color: Colors.white,
                ),
              )
            : const SizedBox.shrink(key: ValueKey<String>('library-badge-empty')),
      ),
    );
  }
}
