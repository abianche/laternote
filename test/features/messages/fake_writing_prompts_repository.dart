import 'package:laternote/core/app_error.dart';
import 'package:laternote/features/messages/data/writing_prompts_repository.dart';

/// In-memory [WritingPromptsRepository]. [enabled] is what survives a
/// restart; [failRead] and [failSave] make storage fail.
class FakeWritingPromptsRepository implements WritingPromptsRepository {
  FakeWritingPromptsRepository({
    this.enabled = true,
    this.failRead = false,
    this.failSave = false,
  });

  bool enabled;
  final bool failRead;
  bool failSave;

  @override
  Future<bool> load() async {
    if (failRead) throw const UnexpectedError();
    return enabled;
  }

  @override
  Future<void> save({required bool enabled}) async {
    if (failSave) throw const UnexpectedError();
    this.enabled = enabled;
  }
}
