import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/app_localizations.dart';
import '../data/app_version.dart';

/// Settings row with the installed version, e.g. `1.0.0 (2)`.
class VersionTile extends ConsumerWidget {
  const VersionTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return ListTile(
      leading: const Icon(Icons.info_outline),
      title: Text(l10n.settingsVersion),
      subtitle: Text(appVersionText(l10n, ref.watch(appVersionProvider))),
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
