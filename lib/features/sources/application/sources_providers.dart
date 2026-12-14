import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../settings/application/settings_providers.dart';
import '../../settings/domain/app_settings.dart';
import '../data/teamx_repository.dart';
import '../domain/source_info.dart';

/// One row of the sources settings section.
class SourceEntry {
  const SourceEntry({required this.info, required this.enabled});

  final SourceInfo info;
  final bool enabled;
}

/// A single Team X reader shared by the feed, the details and the reader.
final Provider<TeamXRepository> teamXRepositoryProvider =
    Provider<TeamXRepository>((Ref ref) {
      final TeamXRepository repository = TeamXRepository();
      ref.onDispose(repository.close);
      return repository;
    });

/// First source the user turned on, or null when all are off.
final Provider<SourceInfo?> activeSourceProvider = Provider<SourceInfo?>((
  Ref ref,
) {
  final Set<String> enabled = ref.watch(
    settingsProvider.select((AppSettings settings) => settings.enabledSources),
  );
  for (final SourceInfo source in AppSources.all) {
    if (enabled.contains(source.id)) return source;
  }
  return null;
});

final Provider<List<SourceEntry>> sourceEntriesProvider =
    Provider<List<SourceEntry>>((Ref ref) {
      final Set<String> enabled = ref.watch(
        settingsProvider.select(
          (AppSettings settings) => settings.enabledSources,
        ),
      );
      return <SourceEntry>[
        for (final SourceInfo source in AppSources.all)
          SourceEntry(info: source, enabled: enabled.contains(source.id)),
      ];
    });
