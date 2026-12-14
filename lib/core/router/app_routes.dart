import '../utils/format.dart';

abstract final class AppRoutes {
  static const String splash = '/';
  static const String latest = '/latest';
  static const String explore = '/explore';
  static const String library = '/library';
  static const String settings = '/settings';
  static const String notifications = '/notifications';
  static const String downloads = '/downloads';

  static String mangaDetail(String id) => '/manga/$id';
  static String reader(String id, double chapter) =>
      '/manga/$id/chapter/${formatChapterNumber(chapter)}';
}
