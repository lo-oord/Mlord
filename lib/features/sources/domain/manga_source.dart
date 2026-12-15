import '../../../core/domain/manga.dart';
import '../../../core/domain/manga_filter.dart';
import '../../latest/domain/manga_meta.dart';
import '../../latest/domain/manga_repository.dart';
import '../../manga_details/domain/manga_chapter.dart';
import '../../manga_details/domain/manga_details.dart';
import '../../manga_details/domain/manga_details_repository.dart';
import '../../reader/domain/reader_page.dart';
import '../../reader/domain/reader_repository.dart';
import 'source_info.dart';

/// What a source can do. The UI hides the parts a source does not support.
class SourceCapabilities {
  const SourceCapabilities({
    this.search = true,
    this.filters = true,
    this.suggestions = true,
    this.random = true,
  });

  final bool search;
  final bool filters;
  final bool suggestions;
  final bool random;

  static const SourceCapabilities full = SourceCapabilities();
}

/// One manga provider. Every source implements this interface only, so the
/// app never talks to a source directly.
abstract interface class MangaSource
    implements MangaRepository, MangaDetailsRepository, ReaderRepository {
  SourceInfo get info;

  SourceCapabilities get capabilities;

  /// Headers the source needs for its images and downloads.
  Map<String, String> get imageHeaders;

  /// The latest list of this source, already ordered newest first by the
  /// source itself. The app keeps this order and does not sort it.
  ///
  /// One work with its chapters, the same data as [fetchDetails].
  Future<List<MangaChapter>> fetchChapters(String mangaId);
}

/// A small shared helper: the network headers every parser needs.
class SourceHeaders {
  const SourceHeaders._();

  static const Map<String, String> browser = <String, String>{
    'User-Agent':
        'Mozilla/5.0 (Linux; Android 14) AppleWebKit/537.36 '
        '(KHTML, like Gecko) Chrome/131.0 Mobile Safari/537.36',
    'Accept':
        'text/html,application/xhtml+xml,application/xml;q=0.9,'
        'image/avif,image/webp,*/*;q=0.8',
    'Accept-Language': 'ar,en-US;q=0.9,en;q=0.8',
  };
}

/// The parsed facts of one work, shared by the source implementations.
typedef SourceMeta = MangaMeta;
typedef SourceManga = Manga;
typedef SourceFilter = MangaFilter;
typedef SourceFacets = MangaFacets;
typedef SourcePage = ReaderPage;
typedef SourceChapter = MangaChapter;
typedef SourceDetails = MangaDetails;
