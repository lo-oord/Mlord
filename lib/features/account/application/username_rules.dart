/// Local mirror of the server username rules.
enum UsernameIssue {
  empty,
  tooShort,
  tooLong,
  invalidChars,
  dots,
  reserved,
}

const Set<String> _reservedUsernames = <String>{
  'admin',
  'administrator',
  'support',
  'mlord',
  'root',
  'moderator',
  'mod',
  'system',
  'help',
  'official',
  'staff',
  'security',
  'api',
  'www',
  'mail',
  'owner',
  'superuser',
  'team',
  'contact',
  'info',
  'null',
  'undefined',
  'test',
};

final RegExp _usernamePattern = RegExp(r'^[a-z0-9_][a-z0-9_.]{1,18}[a-z0-9_]$');
final RegExp _allowedChars = RegExp(r'^[a-z0-9_.]+$');

String sanitizeUsername(String input) => input.trim().toLowerCase();

UsernameIssue? usernameIssue(String raw) {
  final String name = sanitizeUsername(raw);
  if (name.isEmpty) return UsernameIssue.empty;
  if (name.length < 3) return UsernameIssue.tooShort;
  if (name.length > 20) return UsernameIssue.tooLong;
  if (!_allowedChars.hasMatch(name)) return UsernameIssue.invalidChars;
  if (name.startsWith('.') ||
      name.endsWith('.') ||
      name.contains('..')) {
    return UsernameIssue.dots;
  }
  if (_reservedUsernames.contains(name)) return UsernameIssue.reserved;
  if (!_usernamePattern.hasMatch(name)) return UsernameIssue.invalidChars;
  return null;
}

/// Base username used as a starting suggestion from an email or name.
String usernameFromEmail(String email) {
  final String local = email.split('@').first.toLowerCase();
  final String cleaned = local.replaceAll(RegExp(r'[^a-z0-9_.]'), '');
  String name = cleaned.replaceAll(RegExp(r'\.+'), '.');
  while (name.startsWith('.')) {
    name = name.substring(1);
  }
  while (name.endsWith('.')) {
    name = name.substring(0, name.length - 1);
  }
  if (name.length > 16) name = name.substring(0, 16);
  if (name.length < 3) name = 'mlord$name';
  return name;
}

/// Candidate usernames derived from [base] to offer when one is taken.
List<String> usernameCandidates(String base) {
  final String root = sanitizeUsername(base).replaceAll(RegExp(r'[^a-z0-9_.]'), '');
  final String trimmed = root.length > 14 ? root.substring(0, 14) : root;
  final String stem = trimmed.isEmpty ? 'reader' : trimmed;
  return <String>{
    '${stem}1',
    '${stem}12',
    '${stem}7',
    '${stem}_${DateTime.now().millisecondsSinceEpoch % 90 + 10}',
    '${stem}99',
  }.where((String name) => usernameIssue(name) == null).toList(growable: false);
}
