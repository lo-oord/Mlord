/// One manga provider the app can read from.
class SourceInfo {
  const SourceInfo({
    required this.id,
    required this.name,
    required this.logoAsset,
    required this.homepage,
    required this.language,
  });

  final String id;
  final String name;
  final String logoAsset;
  final String homepage;
  final String language;
}

/// Every source that ships with the app.
abstract final class AppSources {
  static const SourceInfo teamX = SourceInfo(
    id: 'teamx',
    name: 'Team X',
    logoAsset: 'assets/icons/teamx.png',
    homepage: 'https://fareeqx.com',
    language: 'ar',
  );

  static const SourceInfo mangatek = SourceInfo(
    id: 'mangatek',
    name: 'MangaTek',
    logoAsset: 'assets/sources/mangatek.png',
    homepage: 'https://mangatek.com',
    language: 'ar',
  );

  static const SourceInfo azora = SourceInfo(
    id: 'azora',
    name: 'Azora',
    logoAsset: 'assets/sources/azora.png',
    homepage: 'https://azorafly.com',
    language: 'ar',
  );

  static const SourceInfo kawiimanga = SourceInfo(
    id: 'kawiimanga',
    name: 'Kawii Manga',
    logoAsset: 'assets/sources/kawiimanga.png',
    homepage: 'https://kawaiimanga.org',
    language: 'ar',
  );

  static const SourceInfo mangaswat = SourceInfo(
    id: 'mangaswat',
    name: 'MangaSwat',
    logoAsset: 'assets/sources/mangaswat.png',
    homepage: 'https://meshmanga.com',
    language: 'ar',
  );

  static const SourceInfo mangatime = SourceInfo(
    id: 'mangatime',
    name: 'MangaTime',
    logoAsset: 'assets/sources/mangatime.png',
    homepage: 'https://mangatime.org',
    language: 'ar',
  );

  static const List<SourceInfo> all = <SourceInfo>[
    teamX,
    mangatek,
    azora,
    kawiimanga,
    mangaswat,
    mangatime,
  ];

  static SourceInfo? byId(String id) {
    for (final SourceInfo source in all) {
      if (source.id == id) return source;
    }
    return null;
  }
}
