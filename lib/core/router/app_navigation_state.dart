import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Small app-wide navigation flags that are not persisted.
class AppNavigationState {
  bool splashDone = false;
}

final Provider<AppNavigationState> appNavigationStateProvider =
    Provider<AppNavigationState>((Ref ref) => AppNavigationState());
