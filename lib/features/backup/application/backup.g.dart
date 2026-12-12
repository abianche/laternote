// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'backup.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The chosen backup folder, or null when backup is off.

@ProviderFor(backupFolder)
final backupFolderProvider = BackupFolderProvider._();

/// The chosen backup folder, or null when backup is off.

final class BackupFolderProvider
    extends
        $FunctionalProvider<
          AsyncValue<BackupFolder?>,
          BackupFolder?,
          FutureOr<BackupFolder?>
        >
    with $FutureModifier<BackupFolder?>, $FutureProvider<BackupFolder?> {
  /// The chosen backup folder, or null when backup is off.
  BackupFolderProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'backupFolderProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$backupFolderHash();

  @$internal
  @override
  $FutureProviderElement<BackupFolder?> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<BackupFolder?> create(Ref ref) {
    return backupFolder(ref);
  }
}

String _$backupFolderHash() => r'cc788442e9a9fbc50db0d4ddb887efa59e700fdb';

/// Chooses, changes or turns off the backup folder and backs up to it.
/// Holds the outcome of the last run: [BackedUp], or null when there is
/// nothing to report.

@ProviderFor(Backup)
final backupProvider = BackupProvider._();

/// Chooses, changes or turns off the backup folder and backs up to it.
/// Holds the outcome of the last run: [BackedUp], or null when there is
/// nothing to report.
final class BackupProvider extends $AsyncNotifierProvider<Backup, BackedUp?> {
  /// Chooses, changes or turns off the backup folder and backs up to it.
  /// Holds the outcome of the last run: [BackedUp], or null when there is
  /// nothing to report.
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

String _$backupHash() => r'3848f13f0e4c957dac6d6726883c25956fc75f47';

/// Chooses, changes or turns off the backup folder and backs up to it.
/// Holds the outcome of the last run: [BackedUp], or null when there is
/// nothing to report.

abstract class _$Backup extends $AsyncNotifier<BackedUp?> {
  FutureOr<BackedUp?> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<BackedUp?>, BackedUp?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<BackedUp?>, BackedUp?>,
              AsyncValue<BackedUp?>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
