import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/routes.dart';
import '../../../core/flavor.dart';
import '../../../l10n/app_localizations.dart';
import '../../app_lock/presentation/app_lock_tile.dart';
import '../../backup/presentation/backup_tiles.dart';
import '../../messages/presentation/development_letters_tiles.dart';
import '../../messages/presentation/letter_transfer_tiles.dart';
import '../../messages/presentation/writing_prompts_tile.dart';
import '../../notifications/presentation/notifications_tile.dart';
import 'appearance_tile.dart';
import 'made_by_tile.dart';
import 'version_tile.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.settingsTitle)),
      body: ListView(
        children: [
          _SectionHeader(l10n.settingsSectionWriting),
          const NotificationsTile(),
          const WritingPromptsTile(),
          _SectionHeader(l10n.settingsSectionAppearance),
          const AppearanceTile(),
          _SectionHeader(l10n.settingsSectionLetters),
          const AppLockTile(),
          const LetterTransferTiles(),
          const BackupTiles(),
          _SectionHeader(l10n.settingsSectionAbout),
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
          if (ref.watch(isDevelopmentProvider)) ...[
            _SectionHeader(l10n.settingsSectionDevelopment),
            const DevelopmentLettersTiles(),
          ],
        ],
      ),
    );
  }
}

/// A section title, announced by screen readers as a heading.
class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      header: true,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 24, 16, 4),
        child: Text(
          title,
          style: theme.textTheme.titleSmall?.copyWith(
            color: theme.colorScheme.primary,
          ),
        ),
      ),
    );
  }
}
