import '../utils/format.dart';

abstract final class AppRoutes {
  static const String splash = '/';
  static const String latest = '/latest';
  static const String explore = '/explore';
  static const String library = '/library';
  static const String settings = '/settings';
  static const String notifications = '/notifications';
  static const String downloads = '/downloads';

  static String mangaDetail(String id, {String source = ''}) =>
      '/manga/$id${source.isEmpty ? '' : '?source=$source'}';

  static String reader(
    String id,
    double chapter, {
    String source = '',
    bool downloaded = false,
  }) {
    final List<String> query = <String>[
      if (source.isNotEmpty) 'source=$source',
      if (downloaded) 'downloaded=1',
    ];
    final String suffix = query.isEmpty ? '' : '?${query.join('&')}';
    return '/manga/$id/chapter/${formatChapterNumber(chapter)}$suffix';
  }
}
