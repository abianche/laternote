import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../app/localization.dart';
import '../data/quick_actions_repository.dart';

part 'quick_action_titles.g.dart';

/// Each quick action's title in the app's language, resolved from the device
/// locales. The OS restarts the app when the device language changes, so
/// reading it at start keeps the titles in step.
@riverpod
String Function(QuickAction action) quickActionTitles(Ref ref) {
  final l10n = deviceLocalizations();
  return (action) => switch (action) {
    QuickAction.sealLetter => l10n.quickActionSealLetter,
    QuickAction.sealedLetters => l10n.quickActionSealedLetters,
  };
}
