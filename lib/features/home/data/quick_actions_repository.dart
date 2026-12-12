import 'package:quick_actions/quick_actions.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'quick_actions_repository.g.dart';

/// The actions offered when the app icon is long-pressed.
enum QuickAction {
  /// Opens compose.
  sealLetter('seal_letter', 'shortcut_seal_letter'),

  /// Opens home on the Sealed tab.
  sealedLetters('sealed_letters', 'shortcut_sealed_letters');

  const QuickAction(this.type, this.icon);

  /// The ID the OS hands back when the action is used.
  final String type;

  /// The native image of the same name: an asset catalog image on iOS, a
  /// drawable on Android.
  final String icon;
}

/// The only code that talks to the quick actions plugin: Home Screen quick
/// actions on iOS, app shortcuts on Android.
class QuickActionsRepository {
  QuickActionsRepository(this._plugin);

  final QuickActions _plugin;

  /// Calls [onAction] for the action that launched the app, if any, and for
  /// each one used while it runs, then offers every action with its title
  /// from [titles]. Plugin failures are rethrown as they come.
  Future<void> start({
    required void Function(QuickAction action) onAction,
    required String Function(QuickAction action) titles,
  }) async {
    await _plugin.initialize((type) {
      for (final action in QuickAction.values) {
        if (action.type == type) onAction(action);
      }
    });
    await _plugin.setShortcutItems([
      for (final action in QuickAction.values)
        ShortcutItem(
          type: action.type,
          localizedTitle: titles(action),
          icon: action.icon,
        ),
    ]);
  }
}

@Riverpod(keepAlive: true)
QuickActionsRepository quickActionsRepository(Ref ref) =>
    QuickActionsRepository(const QuickActions());
