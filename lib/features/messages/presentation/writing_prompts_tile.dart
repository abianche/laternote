import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/app_error.dart';
import '../../../core/error_message.dart';
import '../../../l10n/app_localizations.dart';
import '../application/writing_prompts.dart';

/// Settings switch for the writing prompts compose offers on an empty
/// letter.
class WritingPromptsTile extends ConsumerWidget {
  const WritingPromptsTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final enabled = ref.watch(writingPromptsEnabledProvider).value;
    return SwitchListTile(
      secondary: const Icon(Icons.lightbulb_outline),
      title: Text(l10n.settingsWritingPrompts),
      subtitle: Text(l10n.settingsWritingPromptsSubtitle),
      value: enabled ?? false,
      onChanged: enabled == null ? null : (value) => _set(context, ref, value),
    );
  }

  Future<void> _set(BuildContext context, WidgetRef ref, bool enabled) async {
    final messenger = ScaffoldMessenger.of(context);
    final l10n = AppLocalizations.of(context);
    try {
      await ref
          .read(writingPromptsEnabledProvider.notifier)
          .set(enabled: enabled);
    } on AppError catch (error) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(appErrorText(l10n, error))));
    }
  }
}
