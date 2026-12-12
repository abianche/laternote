import 'package:app_settings/app_settings.dart';
import 'package:flutter_zxing/scanner.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/app_error.dart';

part 'letter_camera_repository.g.dart';

/// Sets up the camera that reads a letter's QR codes. Frames are read on the
/// device and never kept. The camera reports its failures as a
/// [ScannerException]; [errorOf] turns one into an [AppError].
class LetterCameraRepository {
  const LetterCameraRepository();

  /// A camera that reports each QR code in view. It opens, asking for
  /// permission the first time, when its preview is shown. The caller
  /// disposes it.
  ScannerController open() => ScannerController(
    formats: const {BarcodeFormat.qrCode},
    scanWindow: const ScanWindow.full(),
  );

  AppError errorOf(ScannerException error) => switch (error) {
    CameraPermissionException() => const CameraDeniedError(),
    _ => const CameraError(),
  };

  /// Opens this app's page in the device settings.
  Future<void> openSettings() async {
    try {
      await AppSettings.openAppSettings();
    } on Exception {
      throw const UnexpectedError();
    }
  }
}

@Riverpod(keepAlive: true)
LetterCameraRepository letterCameraRepository(Ref ref) =>
    const LetterCameraRepository();
