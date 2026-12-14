import 'package:pigeon/pigeon.dart';

// The contract between Dart and the native code that hides the app's content
// in the app switcher while the app lock is on. Regenerate with
// `dart run pigeon --input pigeons/app_cover.dart`.
@ConfigurePigeon(
  PigeonOptions(
    dartOut: 'lib/features/app_lock/data/app_cover_api.g.dart',
    dartPackageName: 'laternote',
    kotlinOut:
        'android/app/src/main/kotlin/com/althenos/laternote/AppCoverApi.g.kt',
    kotlinOptions: KotlinOptions(
      package: 'com.althenos.laternote',
      errorClassName: 'AppCoverError',
    ),
    swiftOut: 'ios/Runner/AppCoverApi.g.swift',
    swiftOptions: SwiftOptions(errorClassName: 'AppCoverError'),
  ),
)
@HostApi()
abstract class AppCoverHostApi {
  /// Whether the app switcher shows a cover instead of the app's content.
  void setEnabled(bool enabled);

  /// Takes the cover off once the app is back in use and has drawn what may
  /// be seen. Does nothing on Android, which covers only the app switcher.
  void uncover();
}
