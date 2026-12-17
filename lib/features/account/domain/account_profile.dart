/// Row of `public.profiles` for the signed-in user.
class AccountProfile {
  const AccountProfile({
    required this.id,
    required this.username,
    required this.displayName,
    this.avatarUrl,
    this.bio = '',
    this.favoriteGenres = const <String>[],
    this.country,
    this.gender,
    this.createdAt,
    this.usernameChangedAt,
  });

  factory AccountProfile.fromMap(Map<String, dynamic> map) {
    return AccountProfile(
      id: map['id'] as String? ?? '',
      username: map['username'] as String? ?? '',
      displayName: map['display_name'] as String? ?? '',
      avatarUrl: map['avatar_url'] as String?,
      bio: map['bio'] as String? ?? '',
      favoriteGenres:
          (map['favorite_genres'] as List<dynamic>?)
              ?.whereType<String>()
              .toList(growable: false) ??
          const <String>[],
      country: map['country'] as String?,
      gender: map['gender'] as String?,
      createdAt: DateTime.tryParse(map['created_at'] as String? ?? ''),
      usernameChangedAt: DateTime.tryParse(
        map['username_changed_at'] as String? ?? '',
      ),
    );
  }

  final String id;
  final String username;
  final String displayName;

  /// Storage object path `{uid}/file` or preset key `preset:N`.
  final String? avatarUrl;
  final String bio;
  final List<String> favoriteGenres;
  final String? country;
  final String? gender;
  final DateTime? createdAt;
  final DateTime? usernameChangedAt;

  String get handle => '@$username';

  String get initial {
    final String name = displayName.trim();
    if (name.isEmpty) {
      return username.isEmpty ? '?' : username.substring(0, 1).toUpperCase();
    }
    return name.substring(0, 1).toUpperCase();
  }

  bool get isPresetAvatar => avatarUrl != null && avatarUrl!.startsWith('preset:');

  /// Storage object path when the avatar is an uploaded image.
  String? get storageAvatarPath {
    final String? url = avatarUrl;
    if (url == null || url.isEmpty || url.startsWith('preset:') || url.startsWith('http')) {
      return null;
    }
    return url;
  }

  int? get presetAvatarIndex {
    final String? url = avatarUrl;
    if (url == null || !url.startsWith('preset:')) return null;
    return int.tryParse(url.substring('preset:'.length));
  }

  DateTime? get nextUsernameChangeAt =>
      usernameChangedAt?.add(const Duration(days: 30));

  bool get canChangeUsername {
    final DateTime? next = nextUsernameChangeAt;
    return next == null || !DateTime.now().isBefore(next);
  }
}
