import '../utils/format.dart';

abstract final class AppRoutes {
  static const String splash = '/';
  static const String welcome = '/welcome';
  static const String latest = '/latest';
  static const String explore = '/explore';
  static const String library = '/library';
  static const String settings = '/settings';
  static const String notifications = '/notifications';
  static const String downloads = '/downloads';
  static const String login = '/account/login';
  static const String register = '/account/register';
  static const String verifyEmail = '/account/verify';
  static const String forgotPassword = '/account/forgot';
  static const String resetPassword = '/account/reset-password';
  static const String onboarding = '/account/onboarding';
  static const String profile = '/account/profile';
  static const String security = '/account/security';
  static const String terms = '/account/terms';
  static const String privacy = '/account/privacy';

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
