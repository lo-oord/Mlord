import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mlord/core/services/connectivity_service.dart';
import 'package:mlord/core/tokens/app_tokens.dart';
import 'package:mlord/core/theme/app_semantic_colors.dart';
import 'package:mlord/core/theme/app_text_styles.dart';
import 'package:mlord/core/utils/format.dart';

void main() {
  group('format helpers', () {
    test('chapter numbers drop the trailing .0', () {
      expect(formatChapterNumber(12), '12');
      expect(formatChapterNumber(12.0), '12');
      expect(formatChapterNumber(12.5), '12.5');
    });

    test('ratings use one decimal place', () {
      expect(formatRating(8), '8.0');
      expect(formatRating(7.25), '7.3');
    });
  });

  group('design tokens', () {
    test('spacing and radius scales are ordered', () {
      expect(AppSpacing.xs, lessThan(AppSpacing.sm));
      expect(AppSpacing.sm, lessThan(AppSpacing.md));
      expect(AppSpacing.md, lessThan(AppSpacing.lg));
      expect(AppSpacing.lg, lessThan(AppSpacing.xl));
      expect(AppRadius.sm, lessThan(AppRadius.md));
      expect(AppRadius.md, lessThan(AppRadius.lg));
    });

    test('durations are ordered', () {
      expect(AppDurations.fast, lessThan(AppDurations.normal));
      expect(AppDurations.normal, lessThan(AppDurations.slow));
    });

    test('touch targets meet 48dp', () {
      expect(AppTouch.minTarget, greaterThanOrEqualTo(48));
      expect(AppTouch.buttonHeight, greaterThanOrEqualTo(48));
    });

    test('semantic colors exist for all themes', () {
      for (final AppSemanticColors colors in <AppSemanticColors>[
        AppSemanticColors.dark,
        AppSemanticColors.amoled,
        AppSemanticColors.light,
      ]) {
        expect(colors.success, isNot(colors.warning));
        expect(colors.warning, isNot(colors.info));
      }
      final AppSemanticColors lerped = AppSemanticColors.dark.lerp(
        AppSemanticColors.light,
        0.5,
      );
      expect(lerped.success, isA<Color>());
    });

    test('text theme maps the scale', () {
      final TextTheme theme = AppTextStyles.textTheme(
        const Color(0xFF111111),
        const Color(0xFF666666),
      );
      expect(theme.displayLarge, isNotNull);
      expect(theme.titleLarge, isNotNull);
      expect(theme.bodyMedium, isNotNull);
      expect(theme.labelSmall, isNotNull);
    });
  });

  group('connectivity', () {
    test('interface types map to network kind', () {
      expect(networkKindFor(<ConnectivityResult>[]), NetworkKind.none);
      expect(
        networkKindFor(<ConnectivityResult>[ConnectivityResult.none]),
        NetworkKind.none,
      );
      expect(
        networkKindFor(<ConnectivityResult>[
          ConnectivityResult.wifi,
          ConnectivityResult.mobile,
        ]),
        NetworkKind.mobile,
      );
      expect(
        networkKindFor(<ConnectivityResult>[ConnectivityResult.wifi]),
        NetworkKind.wifi,
      );
      expect(
        networkKindFor(<ConnectivityResult>[ConnectivityResult.ethernet]),
        NetworkKind.ethernet,
      );
      expect(
        networkKindFor(<ConnectivityResult>[ConnectivityResult.bluetooth]),
        NetworkKind.none,
      );
    });

    test('state helpers', () {
      const ConnectivityState offline = ConnectivityState(
        quality: NetworkQuality.offline,
        kind: NetworkKind.none,
      );
      expect(offline.isOnline, isFalse);
      expect(offline.isMetered, isFalse);

      const ConnectivityState mobile = ConnectivityState(
        quality: NetworkQuality.weak,
        kind: NetworkKind.mobile,
      );
      expect(mobile.isOnline, isTrue);
      expect(mobile.isMetered, isTrue);
    });
  });
}
