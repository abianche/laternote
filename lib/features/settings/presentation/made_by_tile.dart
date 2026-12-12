import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/app_error.dart';
import '../../../core/error_message.dart';
import '../../../l10n/app_localizations.dart';
import '../data/external_link_repository.dart';

/// The Althenos website, opened from [MadeByTile].
final althenosUrl = Uri.parse('https://althenos.com');

/// Althenos logo for a light theme (dark mark).
const althenosLogoLight = 'assets/althenos/logo-light.png';

/// Althenos logo for a dark theme (light mark).
const althenosLogoDark = 'assets/althenos/logo-dark.png';

/// Low-key Althenos logo and "Made by Althenos" line at the bottom of
/// Settings; one tap target that opens the Althenos website in the browser.
class MadeByTile extends ConsumerWidget {
  const MadeByTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Semantics(
      link: true,
      hint: l10n.settingsMadeByHint,
      child: InkWell(
        onTap: () => _open(context, ref),
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: kMinInteractiveDimension,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Image.asset(
                  theme.brightness == Brightness.dark
                      ? althenosLogoDark
                      : althenosLogoLight,
                  width: 32,
                  height: 32,
                  excludeFromSemantics: true,
                ),
                const SizedBox(height: 8),
                Text(
                  l10n.settingsMadeBy,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _open(BuildContext context, WidgetRef ref) async {
    final messenger = ScaffoldMessenger.of(context);
    final l10n = AppLocalizations.of(context);
    try {
      await ref.read(externalLinkRepositoryProvider).open(althenosUrl);
    } on AppError catch (error) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(appErrorText(l10n, error))));
    }
  }
}
