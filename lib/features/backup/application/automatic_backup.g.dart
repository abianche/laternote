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

/// The last automatic backup that failed while the app runs, for the app to
/// tell the user each time.

@ProviderFor(BackupFailureNotice)
final backupFailureNoticeProvider = BackupFailureNoticeProvider._();

/// The last automatic backup that failed while the app runs, for the app to
/// tell the user each time.
final class BackupFailureNoticeProvider
    extends $NotifierProvider<BackupFailureNotice, BackupFailure?> {
  /// The last automatic backup that failed while the app runs, for the app to
  /// tell the user each time.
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
  Override overrideWithValue(BackupFailure? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<BackupFailure?>(value),
    );
  }
}

String _$backupFailureNoticeHash() =>
    r'89a6b30d55bdd99669d13e7683e9c5fe8ce73f90';

/// The last automatic backup that failed while the app runs, for the app to
/// tell the user each time.

abstract class _$BackupFailureNotice extends $Notifier<BackupFailure?> {
  BackupFailure? build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<BackupFailure?, BackupFailure?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<BackupFailure?, BackupFailure?>,
              BackupFailure?,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Writes the backup, by itself after letters change and when the user asks,
/// and holds how the last one went. Automatic backups are best effort: their
/// failures are recorded and told, but never get in the way of what changed
/// the letters. Changes not backed up yet are remembered and written with
/// the next backup, also after a restart.

@ProviderFor(AutomaticBackup)
final automaticBackupProvider = AutomaticBackupProvider._();

/// Writes the backup, by itself after letters change and when the user asks,
/// and holds how the last one went. Automatic backups are best effort: their
/// failures are recorded and told, but never get in the way of what changed
/// the letters. Changes not backed up yet are remembered and written with
/// the next backup, also after a restart.
final class AutomaticBackupProvider
    extends $AsyncNotifierProvider<AutomaticBackup, BackupStatus> {
  /// Writes the backup, by itself after letters change and when the user asks,
  /// and holds how the last one went. Automatic backups are best effort: their
  /// failures are recorded and told, but never get in the way of what changed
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

String _$automaticBackupHash() => r'59a1c0b3a20ce9a22d896f6160c33bc79593f21c';

/// Writes the backup, by itself after letters change and when the user asks,
/// and holds how the last one went. Automatic backups are best effort: their
/// failures are recorded and told, but never get in the way of what changed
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
