// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'automatic_backup.dart';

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

@ProviderFor(backupEncoder)
final backupEncoderProvider = BackupEncoderProvider._();

final class BackupEncoderProvider
    extends $FunctionalProvider<BackupEncoder, BackupEncoder, BackupEncoder>
    with $Provider<BackupEncoder> {
  BackupEncoderProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'backupEncoderProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$backupEncoderHash();

  @$internal
  @override
  $ProviderElement<BackupEncoder> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  BackupEncoder create(Ref ref) {
    return backupEncoder(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(BackupEncoder value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<BackupEncoder>(value),
    );
  }
}

String _$backupEncoderHash() => r'0ddbf9a2cdec6677bdeecc0a909481e91a4106df';

/// Why an automatic backup failed, for the app to tell the user: set by the
/// first failure only, and cleared once a backup succeeds or the folder
/// changes.

@ProviderFor(BackupFailureNotice)
final backupFailureNoticeProvider = BackupFailureNoticeProvider._();

/// Why an automatic backup failed, for the app to tell the user: set by the
/// first failure only, and cleared once a backup succeeds or the folder
/// changes.
final class BackupFailureNoticeProvider
    extends $NotifierProvider<BackupFailureNotice, BackupProblem?> {
  /// Why an automatic backup failed, for the app to tell the user: set by the
  /// first failure only, and cleared once a backup succeeds or the folder
  /// changes.
  BackupFailureNoticeProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'backupFailureNoticeProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$backupFailureNoticeHash();

  @$internal
  @override
  BackupFailureNotice create() => BackupFailureNotice();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(BackupProblem? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<BackupProblem?>(value),
    );
  }
}

String _$backupFailureNoticeHash() =>
    r'7d360f40685e97d82e598dc5a37116cc4074caab';

/// Why an automatic backup failed, for the app to tell the user: set by the
/// first failure only, and cleared once a backup succeeds or the folder
/// changes.

abstract class _$BackupFailureNotice extends $Notifier<BackupProblem?> {
  BackupProblem? build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<BackupProblem?, BackupProblem?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<BackupProblem?, BackupProblem?>,
              BackupProblem?,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Writes the backup, by itself after letters change and when the user asks,
/// and holds how the last one went. Automatic backups are best effort: their
/// failures are only recorded, so they never get in the way of what changed
/// the letters. Changes not backed up yet are remembered and written with
/// the next backup, also after a restart.

@ProviderFor(AutomaticBackup)
final automaticBackupProvider = AutomaticBackupProvider._();

/// Writes the backup, by itself after letters change and when the user asks,
/// and holds how the last one went. Automatic backups are best effort: their
/// failures are only recorded, so they never get in the way of what changed
/// the letters. Changes not backed up yet are remembered and written with
/// the next backup, also after a restart.
final class AutomaticBackupProvider
    extends $AsyncNotifierProvider<AutomaticBackup, BackupStatus> {
  /// Writes the backup, by itself after letters change and when the user asks,
  /// and holds how the last one went. Automatic backups are best effort: their
  /// failures are only recorded, so they never get in the way of what changed
  /// the letters. Changes not backed up yet are remembered and written with
  /// the next backup, also after a restart.
  AutomaticBackupProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'automaticBackupProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$automaticBackupHash();

  @$internal
  @override
  AutomaticBackup create() => AutomaticBackup();
}

String _$automaticBackupHash() => r'091e38e5f1e7986756bf116779fe352db47262e3';

/// Writes the backup, by itself after letters change and when the user asks,
/// and holds how the last one went. Automatic backups are best effort: their
/// failures are only recorded, so they never get in the way of what changed
/// the letters. Changes not backed up yet are remembered and written with
/// the next backup, also after a restart.

abstract class _$AutomaticBackup extends $AsyncNotifier<BackupStatus> {
  FutureOr<BackupStatus> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<BackupStatus>, BackupStatus>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<BackupStatus>, BackupStatus>,
              AsyncValue<BackupStatus>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
