import 'package:pigeon/pigeon.dart';

// The contract between Dart and the native code that receives letter files
// opened with Laternote from other apps. Regenerate with
// `dart run pigeon --input pigeons/opened_files.dart`.
@ConfigurePigeon(
  PigeonOptions(
    dartOut: 'lib/features/messages/data/opened_files_api.g.dart',
    dartPackageName: 'laternote',
    kotlinOut: 'android/app/src/main/kotlin/com/althenos/laternote/OpenedFilesApi.g.kt',
    kotlinOptions: KotlinOptions(package: 'com.althenos.laternote'),
    swiftOut: 'ios/Runner/OpenedFilesApi.g.swift',
  ),
)
/// Called from Dart.
@HostApi()
abstract class OpenedFilesHostApi {
  /// The content of the file most recently opened with the app, which it
  /// then forgets, or null when there is none. A file over [maxBytes]
  /// fails with the code `too_large`, one that can't be read with
  /// `unreadable`. On Android one that isn't at a `content` address fails
  /// with `refused_address`, and one served by Laternote itself with
  /// `own_file`, both unread. Runs off the main thread, since it reads the file.
  @TaskQueue(type: TaskQueueType.serialBackgroundThread)
  Uint8List? takeOpenedFile(int maxBytes);
}

/// Called from the native side.
@FlutterApi()
abstract class OpenedFilesFlutterApi {
  /// A file was opened with the app while it was running.
  void fileOpened();
}
