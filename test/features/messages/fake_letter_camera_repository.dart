import 'package:flutter_zxing/scanner.dart';
import 'package:laternote/core/app_error.dart';
import 'package:laternote/features/messages/data/letter_camera_repository.dart';

/// [LetterCameraRepository] with no camera: opening it fails with [failure]
/// when set. [settingsError] makes opening the settings fail.
class FakeLetterCameraRepository extends LetterCameraRepository {
  ScannerException? failure;
  AppError? settingsError;
  int settingsOpened = 0;
  final cameras = <FakeCamera>[];

  @override
  ScannerController open() {
    final camera = FakeCamera(this);
    cameras.add(camera);
    return camera;
  }

  @override
  Future<void> openSettings() async {
    settingsOpened++;
    if (settingsError case final error?) throw error;
  }
}

/// A camera with no device behind it.
class FakeCamera extends ScannerController {
  FakeCamera(this._repository);

  final FakeLetterCameraRepository _repository;
  int starts = 0;
  bool disposed = false;

  @override
  Future<void> start() async {
    starts++;
    value = switch (_repository.failure) {
      null => const ScannerState(status: ScannerStatus.starting),
      final error => ScannerState(status: ScannerStatus.error, error: error),
    };
  }

  @override
  void dispose() {
    disposed = true;
    super.dispose();
  }
}
