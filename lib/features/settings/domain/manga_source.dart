/// A manga provider row, ready for real sources later.
class MangaSource {
  const MangaSource({
    required this.id,
    required this.name,
    this.enabled = false,
  });

  final String id;
  final String name;
  final bool enabled;
}
