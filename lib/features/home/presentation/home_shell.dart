import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import '../../../core/l10n/l10n.dart';

import '../../../core/router/app_routes.dart';
import '../../latest/application/latest_providers.dart';
import 'widgets/floating_bottom_nav_bar.dart';

class HomeShell extends ConsumerStatefulWidget {
  const HomeShell({required this.navigationShell, super.key});

  final StatefulNavigationShell navigationShell;

  @override
  ConsumerState<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends ConsumerState<HomeShell>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 260),
    value: 1,
  );

  late final Animation<double> _fade = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeOut,
  );

  List<NavDestinationData> _destinations(BuildContext context) => <NavDestinationData>[
    NavDestinationData(
      label: context.l10n.tabLatest,
      path: AppRoutes.latest,
      icon: PhosphorIconsRegular.clockCounterClockwise,
      selectedIcon: PhosphorIconsFill.clockCounterClockwise,
    ),
    NavDestinationData(
      label: context.l10n.tabExplore,
      path: AppRoutes.explore,
      icon: PhosphorIconsRegular.compass,
      selectedIcon: PhosphorIconsFill.compass,
    ),
    NavDestinationData(
      label: context.l10n.tabLibrary,
      path: AppRoutes.library,
      icon: PhosphorIconsRegular.books,
      selectedIcon: PhosphorIconsFill.books,
    ),
    NavDestinationData(
      label: context.l10n.tabSettings,
      path: AppRoutes.settings,
      icon: PhosphorIconsRegular.gearSix,
      selectedIcon: PhosphorIconsFill.gearSix,
    ),
  ];

  @override
  void didUpdateWidget(covariant HomeShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.navigationShell.currentIndex !=
        widget.navigationShell.currentIndex) {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onDestinationSelected(int index) {
    widget.navigationShell.goBranch(
      index,
      initialLocation: index == widget.navigationShell.currentIndex,
    );
  }

  /// Long press on Latest scrolls it to the top and refreshes it.
  void _onDestinationLongPress(int index) {
    if (index != 0) return;
    HapticFeedback.selectionClick();
    final bool wasLatest = widget.navigationShell.currentIndex == 0;
    if (!wasLatest) {
      widget.navigationShell.goBranch(0);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(latestRefreshSignalProvider.notifier).trigger();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: true,
      body: FadeTransition(
        opacity: _fade,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 0.015),
            end: Offset.zero,
          ).animate(_fade),
          child: widget.navigationShell,
        ),
      ),
      bottomNavigationBar: FloatingBottomNavBar(
        destinations: _destinations(context),
        selectedIndex: widget.navigationShell.currentIndex,
        onDestinationSelected: _onDestinationSelected,
        onDestinationLongPress: _onDestinationLongPress,
      ),
    );
  }
}
