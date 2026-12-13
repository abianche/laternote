import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/app_error.dart';
import '../../../core/error_message.dart';
import '../../../core/ui/app_icon.dart';
import '../../../core/ui/stitches.dart';
import '../../../l10n/app_localizations.dart';
import '../application/app_lock.dart';

/// Asks for the device's own unlock as soon as the app is in use, and again
/// with a button if that was cancelled or failed.
class LockScreen extends ConsumerStatefulWidget {
  const LockScreen({super.key});

  @override
  ConsumerState<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends ConsumerState<LockScreen> {
  late final AppLifecycleListener _lifecycle;

  var _asked = false;
  var _asking = false;
  AppError? _error;

  @override
  void initState() {
    super.initState();
    // The system refuses its prompt while the app is still coming back.
    _lifecycle = AppLifecycleListener(onResume: _askOnce);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed) {
        _askOnce();
      }
    });
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  /// Only once by itself: the prompt can send the app to the background, so
  /// asking on every return would never let go of who cancels it.
  void _askOnce() {
    if (_asked || !mounted) return;
    unawaited(_unlock());
  }

  Future<void> _unlock() async {
    _asked = true;
    setState(() {
      _asking = true;
      _error = null;
    });
    final l10n = AppLocalizations.of(context);
    AppError? error;
    try {
      await ref.read(appLockProvider.notifier).unlock((
        title: l10n.settingsAppLock,
        reason: l10n.appLockUnlockReason,
      ));
    } on AppError catch (e) {
      error = e;
    }
    if (!mounted) return;
    setState(() {
      _asking = false;
      _error = error;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return _LockPage(
      title: l10n.appLockedTitle,
      body: switch (_error) {
        null => null,
        final error => appErrorText(l10n, error),
      },
      button: l10n.appLockUnlock,
      onPressed: _asking ? null : _unlock,
    );
  }
}

/// Says that the lock turned itself off because the device has no unlock of
/// its own any more.
class LockRemovedScreen extends ConsumerWidget {
  const LockRemovedScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return _LockPage(
      title: l10n.appLockRemovedTitle,
      body: l10n.appLockRemovedBody,
      button: l10n.appLockContinue,
      onPressed: ref.read(appLockProvider.notifier).acknowledgeRemoved,
    );
  }
}

class _LockPage extends StatelessWidget {
  const _LockPage({
    required this.title,
    required this.body,
    required this.button,
    required this.onPressed,
  });

  final String title;
  final String? body;
  final String button;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    // A route of its own to screen readers, so they announce its title.
    return Semantics(
      scopesRoute: true,
      explicitChildNodes: true,
      child: Scaffold(
        body: Woven(
          child: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(32),
                child: Column(
                  children: [
                    const AppIcon(),
                    const SizedBox(height: 24),
                    Semantics(
                      namesRoute: true,
                      header: true,
                      child: Text(
                        title,
                        style: text.headlineSmall,
                        textAlign: TextAlign.center,
                      ),
                    ),
                    if (body case final body?) ...[
                      const SizedBox(height: 12),
                      Semantics(
                        liveRegion: true,
                        child: Text(
                          body,
                          style: text.bodyLarge,
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ],
                    const SizedBox(height: 24),
                    FilledButton(onPressed: onPressed, child: Text(button)),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
