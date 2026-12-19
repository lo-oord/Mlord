import 'package:material_ui/material_ui.dart';

/// Semantic colors with enough contrast in the dark, AMOLED and light themes.
@immutable
class AppSemanticColors extends ThemeExtension<AppSemanticColors> {
  const AppSemanticColors({
    required this.success,
    required this.onSuccess,
    required this.successContainer,
    required this.warning,
    required this.onWarning,
    required this.warningContainer,
    required this.info,
    required this.onInfo,
    required this.infoContainer,
  });

  final Color success;
  final Color onSuccess;
  final Color successContainer;
  final Color warning;
  final Color onWarning;
  final Color warningContainer;
  final Color info;
  final Color onInfo;
  final Color infoContainer;

  static const AppSemanticColors dark = AppSemanticColors(
    success: Color(0xFF4ADE80),
    onSuccess: Color(0xFF052E16),
    successContainer: Color(0xFF12351F),
    warning: Color(0xFFFFC24B),
    onWarning: Color(0xFF3A2A00),
    warningContainer: Color(0xFF33270A),
    info: Color(0xFF6FA8FF),
    onInfo: Color(0xFF0A1B36),
    infoContainer: Color(0xFF14243D),
  );

  static const AppSemanticColors amoled = AppSemanticColors(
    success: Color(0xFF4ADE80),
    onSuccess: Color(0xFF052E16),
    successContainer: Color(0xFF0C2816),
    warning: Color(0xFFFFC24B),
    onWarning: Color(0xFF3A2A00),
    warningContainer: Color(0xFF241C08),
    info: Color(0xFF6FA8FF),
    onInfo: Color(0xFF0A1B36),
    infoContainer: Color(0xFF0E1A2C),
  );

  static const AppSemanticColors light = AppSemanticColors(
    success: Color(0xFF157F3C),
    onSuccess: Colors.white,
    successContainer: Color(0xFFE3F4E9),
    warning: Color(0xFF9A6300),
    onWarning: Colors.white,
    warningContainer: Color(0xFFFDF1D6),
    info: Color(0xFF1D5FC4),
    onInfo: Colors.white,
    infoContainer: Color(0xFFE4EEFC),
  );

  static AppSemanticColors of(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return theme.extension<AppSemanticColors>() ??
        (theme.brightness == Brightness.dark ? dark : light);
  }

  @override
  AppSemanticColors copyWith({
    Color? success,
    Color? onSuccess,
    Color? successContainer,
    Color? warning,
    Color? onWarning,
    Color? warningContainer,
    Color? info,
    Color? onInfo,
    Color? infoContainer,
  }) {
    return AppSemanticColors(
      success: success ?? this.success,
      onSuccess: onSuccess ?? this.onSuccess,
      successContainer: successContainer ?? this.successContainer,
      warning: warning ?? this.warning,
      onWarning: onWarning ?? this.onWarning,
      warningContainer: warningContainer ?? this.warningContainer,
      info: info ?? this.info,
      onInfo: onInfo ?? this.onInfo,
      infoContainer: infoContainer ?? this.infoContainer,
    );
  }

  @override
  AppSemanticColors lerp(AppSemanticColors? other, double t) {
    if (other == null) return this;
    return AppSemanticColors(
      success: Color.lerp(success, other.success, t)!,
      onSuccess: Color.lerp(onSuccess, other.onSuccess, t)!,
      successContainer:
          Color.lerp(successContainer, other.successContainer, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      onWarning: Color.lerp(onWarning, other.onWarning, t)!,
      warningContainer:
          Color.lerp(warningContainer, other.warningContainer, t)!,
      info: Color.lerp(info, other.info, t)!,
      onInfo: Color.lerp(onInfo, other.onInfo, t)!,
      infoContainer: Color.lerp(infoContainer, other.infoContainer, t)!,
    );
  }
}
