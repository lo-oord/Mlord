import '../domain/source_ref.dart';

/// Shared hero tag between a feed card and the details cover. The source id
/// keeps two works with the same local id apart.
String mangaCoverHeroTag(String sourceId, String mangaId) =>
    'manga-cover-${mangaKey(sourceId, mangaId)}';
