import 'package:laternote/core/app_error.dart';
import 'package:laternote/features/tutorial/data/tutorial_repository.dart';

/// In-memory [TutorialRepository]. [seen] is what survives a restart;
/// [failRead] and [failSave] make storage fail.
class FakeTutorialRepository implements TutorialRepository {
  FakeTutorialRepository({
    this.seen = false,
    this.failRead = false,
    this.failSave = false,
  });

  bool seen;
  final bool failRead;
  final bool failSave;

  @override
  Future<bool> isSeen() async {
    if (failRead) throw const UnexpectedError();
    return seen;
  }

  @override
  Future<void> markSeen() async {
    if (failSave) throw const UnexpectedError();
    seen = true;
  }
}
