/// Local, fast email checks and common domain typo suggestions.
bool isValidEmail(String value) {
  final String email = value.trim();
  if (email.isEmpty || email.length > 254) return false;
  return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email);
}

const List<String> _commonDomains = <String>[
  'gmail.com',
  'outlook.com',
  'hotmail.com',
  'yahoo.com',
  'icloud.com',
  'protonmail.com',
  'live.com',
];

/// Returns a corrected email when the domain is a close typo of a common one.
String? suggestEmail(String value) {
  final String email = value.trim().toLowerCase();
  final int at = email.indexOf('@');
  if (at <= 0 || at != email.lastIndexOf('@')) return null;
  final String domain = email.substring(at + 1);
  if (domain.isEmpty || _commonDomains.contains(domain)) return null;
  String? best;
  int bestDistance = 3;
  for (final String candidate in _commonDomains) {
    final int distance = _editDistance(domain, candidate);
    if (distance < bestDistance) {
      bestDistance = distance;
      best = candidate;
    }
  }
  if (best == null) return null;
  return '${email.substring(0, at)}@$best';
}

int _editDistance(String a, String b) {
  if (a == b) return 0;
  final List<int> previous = List<int>.generate(b.length + 1, (int i) => i);
  for (int i = 1; i <= a.length; i++) {
    int diagonal = previous[0];
    previous[0] = i;
    for (int j = 1; j <= b.length; j++) {
      final int saved = previous[j];
      final int cost = a.codeUnitAt(i - 1) == b.codeUnitAt(j - 1) ? 0 : 1;
      int value = previous[j] + 1;
      if (previous[j - 1] + 1 < value) value = previous[j - 1] + 1;
      if (diagonal + cost < value) value = diagonal + cost;
      previous[j] = value;
      diagonal = saved;
    }
  }
  return previous[b.length];
}
