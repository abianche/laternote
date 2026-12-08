import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/ui/app_icon.dart';
import '../../../l10n/app_localizations.dart';
import '../data/app_version.dart';
import 'version_tile.dart';

/// Settings row that opens Flutter's license page, which takes the app's name
/// from `MaterialApp.title`.
class LicensesTile extends ConsumerWidget {
  const LicensesTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final version = appVersionText(l10n, ref.watch(appVersionProvider));
    return ListTile(
      leading: const Icon(Icons.description_outlined),
      title: Text(l10n.settingsLicenses),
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
