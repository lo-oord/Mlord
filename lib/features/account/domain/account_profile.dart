import 'package:cloud_firestore/cloud_firestore.dart' show Timestamp;

DateTime? _parseDate(Object? value) {
  if (value is Timestamp) return value.toDate().toUtc();
  if (value is DateTime) return value.toUtc();
  if (value is String) return DateTime.tryParse(value);
  return null;
}

const String _photoPrefix = 'data:image/';

String? _photoBase64(Object? value) {
  if (value is! String || value.isEmpty) return null;
  if (!value.startsWith(_photoPrefix)) return value;
  final int comma = value.indexOf(',');
  if (comma < 0 || comma + 1 >= value.length) return null;
  return value.substring(comma + 1);
}

/// Document `users/{uid}` of the signed-in user.
///
/// Reads the current camelCase schema and the old `profiles/{uid}` schema so
/// existing accounts keep working during the migration.
class AccountProfile {
  const AccountProfile({
    required this.id,
    required this.username,
    required this.displayName,
    this.avatarUrl,
    this.avatarBase64,
    this.bio = '',
    this.birthDate,
    this.country,
    this.gender,
    this.createdAt,
    this.usernameChangedAt,
    this.provider,
    this.profileComplete = true,
  });

  factory AccountProfile.fromMap(Map<String, dynamic> map) {
    final Object? rawPhoto = map['photo'] ?? map['avatar_base64'];
    final String? avatarPreset = map['avatarPreset'] as String?;
    String? avatarUrl = map['avatar_url'] as String?;
    final String? avatarBase64 =
        avatarPreset != null ? null : _photoBase64(rawPhoto);
    if (avatarPreset != null) {
      avatarUrl = avatarPreset;
    } else if (avatarBase64 != null && avatarUrl == null) {
      avatarUrl = 'firestore';
    }
    return AccountProfile(
      id: map['id'] as String? ?? '',
      username: map['username'] as String? ?? '',
      displayName: map['displayName'] as String? ??
          map['display_name'] as String? ??
          '',
      avatarUrl: avatarUrl,
      avatarBase64: avatarBase64,
      bio: map['bio'] as String? ?? '',
      birthDate: _parseDate(map['birthDate'] ?? map['birth_date']),
      country: map['country'] as String?,
      gender: map['gender'] as String?,
      createdAt: _parseDate(map['createdAt'] ?? map['created_at']),
      usernameChangedAt:
          _parseDate(map['usernameChangedAt'] ?? map['username_changed_at']),
      provider: map['provider'] as String?,
      profileComplete: map['profileComplete'] as bool? ?? true,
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
  final DateTime? birthDate;

  /// ISO 3166-1 alpha-2 country code.
  final String? country;
  final String? gender;
  final DateTime? createdAt;
  final DateTime? usernameChangedAt;

  /// `password` or `google`.
  final String? provider;
  final bool profileComplete;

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

  bool get hasPhoto => isPresetAvatar || hasUploadedAvatar;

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
