import 'package:laternote/core/app_error.dart';
import 'package:laternote/features/app_lock/data/app_lock_repository.dart';

/// In-memory [AppLockRepository]. [enabled] is what survives a restart;
/// [result] is how the system prompt ends ([error] makes it fail), and a
/// prompt without a device lock always ends in [UnlockResult.noDeviceLock].
class FakeAppLockRepository implements AppLockRepository {
  FakeAppLockRepository({
    this.enabled = false,
    this.deviceLock = true,
    this.failRead = false,
    this.failSave = false,
  });

  bool enabled;
  bool deviceLock;
  final bool failRead;
  bool failSave;

  UnlockResult result = UnlockResult.unlocked;
  AppError? error;

  /// The reason given in each prompt shown.
  final prompts = <String>[];

  /// Whether the app switcher shows a cover.
  bool covered = false;
  int uncovered = 0;

  @override
  Future<bool> loadEnabled() async {
    if (failRead) throw const UnexpectedError();
    return enabled;
  }

  @override
  Future<void> saveEnabled({required bool enabled}) async {
    if (failSave) throw const UnexpectedError();
    this.enabled = enabled;
  }

  @override
  Future<bool> hasDeviceLock() async => deviceLock;

  @override
  Future<UnlockResult> unlock(UnlockPrompt prompt) async {
    prompts.add(prompt.reason);
    if (error case final error?) throw error;
    return deviceLock ? result : UnlockResult.noDeviceLock;
  }

  @override
  Future<void> setCovered({required bool covered}) async =>
      this.covered = covered;

  @override
  Future<void> uncover() async => uncovered++;
}
