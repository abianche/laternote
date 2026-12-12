import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/ui/knit.dart';
import '../../../l10n/app_localizations.dart';
import '../application/writing_prompts.dart';

/// A stitched card above an empty letter with a question to write about.
/// Its text is only for inspiration and never goes into the letter.
class WritingPromptCard extends ConsumerWidget {
  const WritingPromptCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final index = ref.watch(writingPromptProvider);
    if (index == null) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final knit = Knit.of(context);
    final prompt = ref.read(writingPromptProvider.notifier);
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 8, 4, 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.lightbulb_outline,
                  color: theme.colorScheme.secondary,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    l10n.composePromptLabel,
                    style: knit.label.copyWith(
                      color: theme.colorScheme.secondary,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: l10n.composePromptDismiss,
                  icon: const Icon(Icons.close),
                  onPressed: prompt.dismiss,
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.only(right: 14),
              child: AnimatedSwitcher(
                duration: MediaQuery.disableAnimationsOf(context)
                    ? Duration.zero
                    : const Duration(milliseconds: 250),
                child: Text(
                  writingPromptText(l10n, index),
                  key: ValueKey(index),
                  style: theme.textTheme.bodyLarge,
                ),
              ),
            ),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton.icon(
                onPressed: prompt.next,
                icon: const Icon(Icons.refresh),
                label: Text(l10n.composePromptAnother),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The text of prompt [index], from 0 to [writingPromptCount] - 1.
String writingPromptText(AppLocalizations l10n, int index) => [
  l10n.writingPrompt1,
  l10n.writingPrompt2,
  l10n.writingPrompt3,
  l10n.writingPrompt4,
  l10n.writingPrompt5,
  l10n.writingPrompt6,
  l10n.writingPrompt7,
  l10n.writingPrompt8,
  l10n.writingPrompt9,
  l10n.writingPrompt10,
  l10n.writingPrompt11,
  l10n.writingPrompt12,
  l10n.writingPrompt13,
  l10n.writingPrompt14,
  l10n.writingPrompt15,
  l10n.writingPrompt16,
  l10n.writingPrompt17,
  l10n.writingPrompt18,
  l10n.writingPrompt19,
  l10n.writingPrompt20,
  l10n.writingPrompt21,
  l10n.writingPrompt22,
  l10n.writingPrompt23,
  l10n.writingPrompt24,
  l10n.writingPrompt25,
  l10n.writingPrompt26,
  l10n.writingPrompt27,
  l10n.writingPrompt28,
  l10n.writingPrompt29,
  l10n.writingPrompt30,
][index];
