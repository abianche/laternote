import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/app_error.dart';
import '../../../core/ui/stitches.dart';
import '../application/app_lock.dart';
import '../data/app_lock_repository.dart';
import 'lock_screen.dart';

/// Shows the lock screen instead of [child], the whole navigator, while the
/// app is locked. [child] isn't built before the first unlock; later it is
/// kept, out of sight, so nothing the user was doing is lost.
class AppLockGate extends ConsumerStatefulWidget {
  const AppLockGate({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<AppLockGate> createState() => _AppLockGateState();
}

class _AppLockGateState extends ConsumerState<AppLockGate>
    with WidgetsBindingObserver {
  late final AppLifecycleListener _lifecycle;

  var _wasOpen = false;

  /// Whether the navigator under the lock can go back.
  var _childCanPop = false;

  bool get _open => ref.read(appLockProvider).value?.isOpen ?? false;

  @override
  void initState() {
    super.initState();
    // Before the router's own, so back does nothing to the hidden screens.
    WidgetsBinding.instance.addObserver(this);
    _lifecycle = AppLifecycleListener(
      onHide: () => ref.read(appLockProvider.notifier).left(),
      onShow: () => ref.read(appLockProvider.notifier).returned(),
      onResume: _uncover,
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Future<bool> didPopRoute() async => !_open;

  Future<void> _uncover() async {
    WidgetsBinding.instance.scheduleFrame();
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted) return;
    try {
      await ref.read(appLockRepositoryProvider).uncover();
    } on AppError {
      // The next return to the app tries again.
    }
  }

  /// Tells the OS whether the app handles back itself: never while locked,
  /// when back leaves the app.
  void _announceBack() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (!mounted) return;
    NavigationNotification(
      canHandlePop: _open && _childCanPop,
    ).dispatch(context);
  });

  @override
  Widget build(BuildContext context) {
    ref.listen(appLockProvider, (_, _) => _announceBack());
    final status = ref.watch(appLockProvider).value;
    final open = status?.isOpen ?? false;
    _wasOpen |= open;
    return Stack(
      fit: StackFit.expand,
      children: [
        if (_wasOpen)
          Offstage(
            key: const ValueKey('app'),
            offstage: !open,
            child: TickerMode(
              enabled: open,
              child: ExcludeFocus(
                excluding: !open,
                child: NotificationListener<NavigationNotification>(
                  onNotification: (notification) {
                    _childCanPop = notification.canHandlePop;
                    return !_open;
                  },
                  child: widget.child,
                ),
              ),
            ),
          ),
        if (!open)
          // Its own messenger, so a notice already showing in the app, which
          // can name who a letter is from, isn't shown here too.
          ScaffoldMessenger(
            key: const ValueKey('lock'),
            child: switch (status) {
              AppLockStatus.locked => const LockScreen(),
              AppLockStatus.deviceLockRemoved => const LockRemovedScreen(),
              // Reading the setting takes a moment: no spinner, just the wool.
              _ => const Scaffold(body: Woven(child: SizedBox.expand())),
            },
          ),
      ],
    );
  }
}
