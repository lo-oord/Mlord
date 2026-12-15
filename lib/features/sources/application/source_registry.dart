import '../data/azora_source.dart';
import '../data/despairmanga_source.dart';
import '../data/hizomanga_source.dart';
import '../data/kawiimanga_source.dart';
import '../data/lavascans_source.dart';
import '../data/mangaonline_source.dart';
import '../data/mangatek_source.dart';
import '../data/mangaswat_source.dart';
import '../data/mangatime_source.dart';
import '../data/procomic_source.dart';
import '../data/teamx_source.dart';
import '../domain/manga_source.dart';

/// Every source that ships with the app.
///
/// Add a source: create its class, then add one `register` line below.
class SourceRegistry {
  SourceRegistry._();

  static final SourceRegistry instance = SourceRegistry._();

  final Map<String, MangaSource> _sources = <String, MangaSource>{};

  void register(MangaSource source) {
    _sources[source.info.id] = source;
  }

  List<MangaSource> get all => _sources.values.toList(growable: false);

  MangaSource? byId(String id) => _sources[id];

  String get defaultSourceId =>
      _sources.isEmpty ? '' : _sources.values.first.info.id;

  /// Builds the built-in sources once.
  void registerDefaults() {
    register(TeamXSource());
    register(MangaTekSource());
    register(AzoraSource());
    register(KawaiiMangaSource());
    register(MangaSwatSource());
    register(MangaTimeSource());
    register(MangaOnlineSource());
    register(HizoMangaSource());
    register(ProComicSource());
    register(LavaScansSource());
    register(DespairMangaSource());
  }
}
