import 'package:laternote/features/home/data/quick_actions_repository.dart';

/// [QuickActionsRepository] that keeps what [start] was given: [use] plays
/// an action as if the OS handed it over, and [titles] gives the titles
/// offered. [error] makes [start] fail.
class FakeQuickActionsRepository implements QuickActionsRepository {
  void Function(QuickAction action)? _onAction;
  String Function(QuickAction action)? titles;
  Object? error;

  /// Played as soon as [start] runs, as the one that launched the app.
  QuickAction? launchAction;

  @override
  Future<void> start({
    required void Function(QuickAction action) onAction,
    required String Function(QuickAction action) titles,
  }) async {
    if (error case final error?) throw error;
    _onAction = onAction;
    this.titles = titles;
    if (launchAction case final action?) onAction(action);
  }

  void use(QuickAction action) => _onAction!(action);
}
