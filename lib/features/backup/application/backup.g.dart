// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'backup.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Chooses, changes or turns off the backup folder and backs up to it.
/// Holds the outcome of the last run, or null when there is nothing to
/// report.

@ProviderFor(Backup)
final backupProvider = BackupProvider._();

/// Chooses, changes or turns off the backup folder and backs up to it.
/// Holds the outcome of the last run, or null when there is nothing to
/// report.
final class BackupProvider
    extends $AsyncNotifierProvider<Backup, BackupOutcome?> {
  /// Chooses, changes or turns off the backup folder and backs up to it.
  /// Holds the outcome of the last run, or null when there is nothing to
  /// report.
  BackupProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'backupProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$backupHash();

  @$internal
  @override
  Backup create() => Backup();
}

String _$backupHash() => r'a4a54ba83308432978222e6986eed01a6fc4f7e2';

/// Chooses, changes or turns off the backup folder and backs up to it.
/// Holds the outcome of the last run, or null when there is nothing to
/// report.

abstract class _$Backup extends $AsyncNotifier<BackupOutcome?> {
  FutureOr<BackupOutcome?> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<BackupOutcome?>, BackupOutcome?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<BackupOutcome?>, BackupOutcome?>,
              AsyncValue<BackupOutcome?>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
