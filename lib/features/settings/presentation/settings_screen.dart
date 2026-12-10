import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/routes.dart';
import '../../../l10n/app_localizations.dart';
import '../../messages/presentation/letter_transfer_tiles.dart';
import '../../messages/presentation/writing_prompts_tile.dart';
import '../../notifications/presentation/notifications_tile.dart';
import 'appearance_tile.dart';
import 'made_by_tile.dart';
import 'version_tile.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.settingsTitle)),
      body: ListView(
        children: [
          const NotificationsTile(),
          const AppearanceTile(),
          const WritingPromptsTile(),
          const LetterTransferTiles(),
          ListTile(
            leading: const Icon(Icons.help_outline),
            title: Text(l10n.settingsTutorial),
            onTap: () => context.go(Routes.tutorial),
          ),
          ListTile(
            leading: const Icon(Icons.privacy_tip_outlined),
            title: Text(l10n.settingsPrivacy),
            onTap: () => context.go(Routes.privacy),
          ),
          const VersionTile(),
          const MadeByTile(),
        ],
      ),
    );
  }
}
