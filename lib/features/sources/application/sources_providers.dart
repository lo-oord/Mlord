import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../settings/application/settings_providers.dart';
import '../../settings/domain/app_settings.dart';
import '../domain/manga_source.dart';
import '../domain/source_info.dart';
import 'source_registry.dart';

/// The registry of every source the app can serve.
final Provider<SourceRegistry> sourceRegistryProvider =
    Provider<SourceRegistry>((Ref ref) {
      final SourceRegistry registry = SourceRegistry.instance;
      if (registry.all.isEmpty) registry.registerDefaults();
      return registry;
    });

/// The one source that feeds the feed, explore and every new request.
final Provider<String> activeSourceIdProvider = Provider<String>((Ref ref) {
  return ref.watch(
    settingsProvider.select((AppSettings settings) => settings.activeSourceId),
  );
});

final Provider<MangaSource?> activeSourceProvider = Provider<MangaSource?>((
  Ref ref,
) {
  final SourceRegistry registry = ref.watch(sourceRegistryProvider);
  final String id = ref.watch(activeSourceIdProvider);
  return registry.byId(id) ??
      (registry.all.isEmpty ? null : registry.all.first);
});

/// Any registered source, whatever the active one is. Disabling a source
/// only stops browsing, never reading or updating saved works.
final sourceByIdProvider = Provider.family<MangaSource?, String>((
  Ref ref,
  String id,
) {
  return ref.watch(sourceRegistryProvider).byId(id);
});

/// One row of the sources settings section.
class SourceEntry {
  const SourceEntry({required this.source, required this.active});

  final MangaSource source;
  final bool active;

  SourceInfo get info => source.info;
}

final Provider<List<SourceEntry>> sourceEntriesProvider =
    Provider<List<SourceEntry>>((Ref ref) {
      final SourceRegistry registry = ref.watch(sourceRegistryProvider);
      final String activeId = ref.watch(activeSourceProvider)?.info.id ?? '';
      final List<SourceEntry> entries = <SourceEntry>[
        for (final MangaSource source in registry.all)
          SourceEntry(source: source, active: source.info.id == activeId),
      ];
      entries.sort((SourceEntry a, SourceEntry b) {
        if (a.active != b.active) return a.active ? -1 : 1;
        return a.info.name.compareTo(b.info.name);
      });
      return entries;
    });
