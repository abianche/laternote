import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/app_error.dart';
import '../../../core/error_message.dart';
import '../../../l10n/app_localizations.dart';
import '../application/app_lock.dart';

/// Settings switch for the app lock. Without a device passcode or biometrics
/// it can't be turned on and says why.
class AppLockTile extends ConsumerStatefulWidget {
  const AppLockTile({super.key});

  @override
  ConsumerState<AppLockTile> createState() => _AppLockTileState();
}

class _AppLockTileState extends ConsumerState<AppLockTile> {
  late final AppLifecycleListener _lifecycle;

  var _changing = false;

  @override
  void initState() {
    super.initState();
    // The user may have set or removed it in the device settings.
    _lifecycle = AppLifecycleListener(
      onResume: () => ref.invalidate(hasDeviceLockProvider),
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _set(bool enabled) async {
    final messenger = ScaffoldMessenger.of(context);
    final l10n = AppLocalizations.of(context);
    setState(() => _changing = true);
    try {
      await ref.read(appLockProvider.notifier).setEnabled((
        title: l10n.settingsAppLock,
        reason: enabled ? l10n.appLockTurnOnReason : l10n.appLockTurnOffReason,
      ), enabled: enabled);
    } on AppError catch (error) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(appErrorText(l10n, error))));
    }
    if (mounted) setState(() => _changing = false);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final on = ref.watch(appLockProvider).value?.isOn ?? false;
    // If it can't be told, trying to turn the lock on will.
    final hasDeviceLock = switch (ref.watch(hasDeviceLockProvider)) {
      AsyncData(:final value) => value,
      AsyncError() => true,
      _ => null,
    };
    return SwitchListTile(
      secondary: const Icon(Icons.lock_outline),
      title: Text(l10n.settingsAppLock),
      subtitle: Text(
        !on && hasDeviceLock == false
            ? l10n.settingsAppLockNeedsDeviceLock
            : l10n.settingsAppLockSubtitle,
      ),
      value: on,
      onChanged: _changing || (!on && hasDeviceLock != true) ? null : _set,
    );
  }
}
