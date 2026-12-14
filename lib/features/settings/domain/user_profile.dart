/// Local profile shown in settings until real accounts arrive.
class UserProfile {
  const UserProfile({
    required this.displayName,
    required this.username,
    this.avatarAsset,
  });

  final String displayName;

  /// Stored with the leading `@`.
  final String username;

  /// Null until the user can upload a picture; the header then shows initials.
  final String? avatarAsset;

  String get initial =>
      displayName.trim().isEmpty ? '?' : displayName.trim().substring(0, 1).toUpperCase();
}
