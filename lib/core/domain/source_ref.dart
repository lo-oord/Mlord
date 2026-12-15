/// Identity of a work: the source that holds it plus its own id there.
const String kKeySeparator = '|';

String mangaKey(String sourceId, String mangaId) =>
    sourceId.isEmpty ? mangaId : '$sourceId$kKeySeparator$mangaId';

String chapterKey(String sourceId, String mangaId, double chapter) =>
    '${mangaKey(sourceId, mangaId)}$kKeySeparator${chapter.toStringAsFixed(3)}';

class MangaRef {
  const MangaRef({required this.sourceId, required this.mangaId});

  factory MangaRef.fromKey(String key) {
    final int index = key.indexOf(kKeySeparator);
    if (index <= 0) return MangaRef(sourceId: '', mangaId: key);
    return MangaRef(
      sourceId: key.substring(0, index),
      mangaId: key.substring(index + 1),
    );
  }

  final String sourceId;
  final String mangaId;

  String get key => mangaKey(sourceId, mangaId);

  @override
  bool operator ==(Object other) =>
      other is MangaRef &&
      other.sourceId == sourceId &&
      other.mangaId == mangaId;

  @override
  int get hashCode => Object.hash(sourceId, mangaId);
}
