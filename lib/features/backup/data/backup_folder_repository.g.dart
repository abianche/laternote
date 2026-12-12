// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'backup_folder_repository.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(backupFolderRepository)
final backupFolderRepositoryProvider = BackupFolderRepositoryProvider._();

final class BackupFolderRepositoryProvider
    extends
        $FunctionalProvider<
          BackupFolderRepository,
          BackupFolderRepository,
          BackupFolderRepository
        >
    with $Provider<BackupFolderRepository> {
  BackupFolderRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'backupFolderRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$backupFolderRepositoryHash();

  @$internal
  @override
  $ProviderElement<BackupFolderRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  BackupFolderRepository create(Ref ref) {
    return backupFolderRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(BackupFolderRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<BackupFolderRepository>(value),
    );
  }
}

String _$backupFolderRepositoryHash() =>
    r'ec9e01db00e25c433fb1069e5d598e2055b52720';
