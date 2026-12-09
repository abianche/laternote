import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/ui/app_icon.dart';
import '../../../l10n/app_localizations.dart';
import '../data/app_version.dart';

/// Settings row with the installed version, e.g. `1.0.0 (2)`. Tapping it opens
/// Flutter's license page, which takes the app's name from `MaterialApp.title`.
class VersionTile extends ConsumerWidget {
  const VersionTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final version = appVersionText(l10n, ref.watch(appVersionProvider));
    return ListTile(
      leading: const Icon(Icons.info_outline),
      title: Text(l10n.settingsVersion),
      subtitle: Text(version),
      onTap: () => showLicensePage(
        context: context,
        applicationVersion: version,
        applicationIcon: const Padding(
          padding: EdgeInsets.symmetric(vertical: 12),
          child: AppIcon(),
        ),
      ),
    );
  }
}

/// The version as shown in Settings and on the license page.
String appVersionText(AppLocalizations l10n, AsyncValue<AppVersion> version) =>
    switch (version) {
      AsyncData(value: (:final version, :final build)) =>
        l10n.settingsVersionValue(version, build),
      AsyncError() => l10n.settingsVersionUnavailable,
      _ => '…',
    };
