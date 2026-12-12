import 'package:pigeon/pigeon.dart';

// The contract between Dart and the native code that keeps access to the
// backup folder the user picks and writes files in it. Regenerate with
// `dart run pigeon --input pigeons/backup_folder.dart`.
@ConfigurePigeon(
  PigeonOptions(
    dartOut: 'lib/features/backup/data/backup_folder_api.g.dart',
    dartPackageName: 'laternote',
    kotlinOut: 'android/app/src/main/kotlin/com/althenos/laternote/BackupFolderApi.g.kt',
    kotlinOptions: KotlinOptions(
      package: 'com.althenos.laternote',
      // OpenedFilesApi.g.kt already defines the default FlutterError.
      errorClassName: 'BackupFolderError',
    ),
    swiftOut: 'ios/Runner/BackupFolderApi.g.swift',
    // OpenedFilesApi.g.swift already defines the default PigeonError.
    swiftOptions: SwiftOptions(errorClassName: 'BackupFolderError'),
  ),
)
/// A folder the app keeps access to across restarts and reboots.
class PickedFolder {
  PickedFolder({required this.access, required this.name});

  /// Opaque handle to the folder: a bookmark on iOS, a tree URI on Android.
  String access;

  /// The folder's name, to show the user.
  String name;
}

/// Called from Dart. Failures use the codes `folder_missing` (the folder
/// is gone or can't be resolved), `permission_lost` (the app may no longer
/// write there), `no_space`, `unsupported_folder` (the folder's provider
/// can't create or rename files), `too_large` (a file to read is over its
/// cap) and `write_failed` (any other).
@HostApi()
abstract class BackupFolderHostApi {
  /// Shows the system folder picker and keeps access to the chosen folder,
  /// or returns null when the user cancels. On Android it first checks that
  /// a file can be created, renamed and deleted there.
  @async
  PickedFolder? pickFolder();

  /// Gives up access to the folder behind [access].
  void releaseFolder(String access);

  /// The content of the file [name] in the folder, downloaded first if its
  /// provider keeps it online, or null when it isn't there. A file over
  /// [maxBytes] is refused.
  @TaskQueue(type: TaskQueueType.serialBackgroundThread)
  Uint8List? readFile(String access, String name, int maxBytes);

  /// Writes [bytes] to the file [name] in the folder, replacing it. The
  /// write itself is not atomic. Returns a fresh handle when the old one
  /// went stale, otherwise null.
  @TaskQueue(type: TaskQueueType.serialBackgroundThread)
  String? writeFile(String access, String name, Uint8List bytes);

  /// Renames the file [from] to [to] in the folder, replacing [to].
  @TaskQueue(type: TaskQueueType.serialBackgroundThread)
  void replaceFile(String access, String from, String to);

  /// Deletes the file [name] in the folder, if it is there.
  @TaskQueue(type: TaskQueueType.serialBackgroundThread)
  void deleteFile(String access, String name);
}
