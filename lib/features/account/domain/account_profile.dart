import 'package:cloud_firestore/cloud_firestore.dart' show Timestamp;

DateTime? _parseDate(Object? value) {
  if (value is Timestamp) return value.toDate().toUtc();
  if (value is DateTime) return value.toUtc();
  if (value is String) return DateTime.tryParse(value);
  return null;
}

/// Document `profiles/{uid}` for the signed-in user.
class AccountProfile {
  const AccountProfile({
    required this.id,
    required this.username,
    required this.displayName,
    this.avatarUrl,
    this.avatarBase64,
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
      avatarBase64: map['avatar_base64'] as String?,
      bio: map['bio'] as String? ?? '',
      favoriteGenres:
          (map['favorite_genres'] as List<dynamic>?)
              ?.whereType<String>()
              .toList(growable: false) ??
          const <String>[],
      country: map['country'] as String?,
      gender: map['gender'] as String?,
      createdAt: _parseDate(map['created_at']),
      usernameChangedAt: _parseDate(map['username_changed_at']),
    );
  }

  final String id;
  final String username;
  final String displayName;

  /// Preset key `preset:N` or the marker `firestore` for an uploaded image.
  final String? avatarUrl;

  /// Base64 JPEG stored inside the profile document (free plan, no Storage).
  final String? avatarBase64;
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

  bool get isPresetAvatar =>
      avatarUrl != null && avatarUrl!.startsWith('preset:');

  bool get hasUploadedAvatar =>
      avatarBase64 != null && avatarBase64!.isNotEmpty;

  /// Marker returned by [uploadAvatar] when an image is set.
  String? get storageAvatarPath {
    final String? url = avatarUrl;
    if (url == null ||
        url.isEmpty ||
        url.startsWith('preset:') ||
        url.startsWith('http')) {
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
