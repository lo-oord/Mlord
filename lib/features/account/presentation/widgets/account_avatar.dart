import 'dart:convert';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../../core/constants/app_sizes.dart';
import '../../../../core/storage/app_image_cache.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../domain/account_profile.dart';

class AvatarPreset {
  const AvatarPreset({
    required this.index,
    required this.colors,
    required this.icon,
  });

  final int index;
  final List<Color> colors;
  final IconData icon;
}

const List<AvatarPreset> avatarPresets = <AvatarPreset>[
  AvatarPreset(
    index: 0,
    colors: <Color>[Color(0xFFF2142B), Color(0xFFAD0C1C)],
    icon: PhosphorIconsFill.flame,
  ),
  AvatarPreset(
    index: 1,
    colors: <Color>[Color(0xFFFF7A59), Color(0xFFD9482B)],
    icon: PhosphorIconsFill.heart,
  ),
  AvatarPreset(
    index: 2,
    colors: <Color>[Color(0xFFFFC24B), Color(0xFFD98E12)],
    icon: PhosphorIconsFill.star,
  ),
  AvatarPreset(
    index: 3,
    colors: <Color>[Color(0xFF3FBF7F), Color(0xFF1E8A57)],
    icon: PhosphorIconsFill.plant,
  ),
  AvatarPreset(
    index: 4,
    colors: <Color>[Color(0xFF35C2C8), Color(0xFF148A95)],
    icon: PhosphorIconsFill.butterfly,
  ),
  AvatarPreset(
    index: 5,
    colors: <Color>[Color(0xFF4C8DFF), Color(0xFF2259C9)],
    icon: PhosphorIconsFill.rocket,
  ),
  AvatarPreset(
    index: 6,
    colors: <Color>[Color(0xFF7C6BFF), Color(0xFF4B3BC4)],
    icon: PhosphorIconsFill.planet,
  ),
  AvatarPreset(
    index: 7,
    colors: <Color>[Color(0xFFC86BFF), Color(0xFF8A34C9)],
    icon: PhosphorIconsFill.crown,
  ),
  AvatarPreset(
    index: 8,
    colors: <Color>[Color(0xFFFF6BA8), Color(0xFFC93675)],
    icon: PhosphorIconsFill.flower,
  ),
  AvatarPreset(
    index: 9,
    colors: <Color>[Color(0xFF8A90A0), Color(0xFF565C6B)],
    icon: PhosphorIconsFill.cat,
  ),
  AvatarPreset(
    index: 10,
    colors: <Color>[Color(0xFF5FD0A0), Color(0xFF2E8F69)],
    icon: PhosphorIconsFill.coffee,
  ),
  AvatarPreset(
    index: 11,
    colors: <Color>[Color(0xFF9C7B5B), Color(0xFF6A4E36)],
    icon: PhosphorIconsFill.ghost,
  ),
];

class AvatarPresetView extends StatelessWidget {
  const AvatarPresetView({required this.index, this.iconSize, super.key});

  final int index;
  final double? iconSize;

  @override
  Widget build(BuildContext context) {
    final AvatarPreset preset =
        avatarPresets[index.clamp(0, avatarPresets.length - 1)];
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: preset.colors,
        ),
      ),
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final double side = iconSize ?? constraints.biggest.shortestSide * 0.46;
          return Center(
            child: Icon(
              preset.icon,
              size: side.isFinite ? side : 32,
              color: Colors.white.withValues(alpha: 0.94),
            ),
          );
        },
      ),
    );
  }
}

/// Avatar of the account: uploaded storage image, preset avatar or a letter.
class AccountAvatar extends StatelessWidget {
  const AccountAvatar({
    required this.profile,
    this.fallbackInitial = '?',
    this.size = AppSizes.profileAvatarSize,
    this.borderWidth = 2.5,
    this.showRing = true,
    super.key,
  });

  final AccountProfile? profile;
  final String fallbackInitial;
  final double size;
  final double borderWidth;
  final bool showRing;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final Widget inner = ClipOval(child: _buildImage(context, scheme));
    final Widget framed = Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(showRing ? borderWidth : 0),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: showRing
            ? const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: <Color>[AppColors.brandSoft, AppColors.brandDeep],
              )
            : null,
        border: showRing ? null : Border.all(color: scheme.outlineVariant),
      ),
      child: Container(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: scheme.surfaceContainerHigh,
          border: showRing ? Border.all(color: scheme.surface, width: 2.5) : null,
        ),
        clipBehavior: Clip.antiAlias,
        alignment: Alignment.center,
        child: inner,
      ),
    );
    return framed;
  }

  Widget _buildImage(BuildContext context, ColorScheme scheme) {
    final String? url = profile?.avatarUrl;
    if (url == null || url.isEmpty) return _initial(scheme);
    final int? preset = profile?.presetAvatarIndex;
    if (preset != null) return AvatarPresetView(index: preset);
    final String? encoded = profile?.avatarBase64;
    if (encoded != null && encoded.isNotEmpty) {
      try {
        return Image.memory(
          base64Decode(encoded),
          width: size,
          height: size,
          fit: BoxFit.cover,
          gaplessPlayback: true,
          errorBuilder:
              (BuildContext context, Object error, StackTrace? stack) =>
                  _initial(scheme),
        );
      } on FormatException {
        return _initial(scheme);
      }
    }
    if (url.startsWith('http')) return _remote(url, url, scheme);
    return _initial(scheme);
  }

  Widget _remote(String imageUrl, String cacheKey, ColorScheme scheme) {
    if (imageUrl.isEmpty) return _initial(scheme);
    return CachedNetworkImage(
      imageUrl: imageUrl,
      cacheKey: 'avatar:$cacheKey',
      cacheManager: AppImageCache.manager,
      fit: BoxFit.cover,
      width: size,
      height: size,
      fadeInDuration: const Duration(milliseconds: 200),
      placeholder: (BuildContext context, String url) =>
          ColoredBox(color: scheme.surfaceContainerHigh),
      errorWidget: (BuildContext context, String url, Object error) =>
          _initial(scheme),
    );
  }

  Widget _initial(ColorScheme scheme) {
    return ColoredBox(
      color: scheme.surfaceContainerHigh,
      child: Center(
        child: Text(
          fallbackInitial,
          style: AppTextStyles.display.copyWith(
            fontSize: size * 0.36,
            color: scheme.onSurface,
          ),
        ),
      ),
    );
  }
}
