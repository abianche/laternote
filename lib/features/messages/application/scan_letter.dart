import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_zxing/scanner.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/app_error.dart';
import '../data/letter_camera_repository.dart';
import '../data/letter_codes.dart';
import 'receive_letter.dart';

part 'scan_letter.g.dart';

/// The camera that reads a letter's QR codes, closed when no longer shown.
@riverpod
Raw<ScannerController> letterCamera(Ref ref) {
  final camera = ref.watch(letterCameraRepositoryProvider).open();
  ref.onDispose(camera.dispose);
  return camera;
}

/// How far reading a letter's QR codes is: [found] of [total] codes (0 before
/// the first one), whether the last code read isn't part of a letter, and
/// whether every code was read.
typedef LetterScan = ({int found, int total, bool unknownCode, bool done});

/// Collects the QR codes of a letter and, once it has them all, receives it
/// like a letter file. The outcome is in [receiveLetterProvider].
@riverpod
class ScanLetter extends _$ScanLetter {
  final _parts = LetterCodeParts();

  @override
  LetterScan build() => (found: 0, total: 0, unknownCode: false, done: false);

  /// Takes the content of a QR code the camera read.
  void add(Uint8List code) {
    if (state.done) return;
    final known = _parts.add(code);
    final gift = known ? _parts.gift : null;
    // The screen closes when done, so this may be gone after the state is set.
    final receive = ref.read(receiveLetterProvider.notifier);
    state = (
      found: _parts.found,
      total: _parts.total,
      unknownCode: !known,
      done: gift != null,
    );
    if (gift != null) unawaited(receive.receiveScanned(gift));
  }

  /// What to tell the user about camera failure [error].
  AppError errorOf(ScannerException error) =>
      ref.read(letterCameraRepositoryProvider).errorOf(error);

  /// Opens the device settings, to allow the camera. Returns whether they
  /// could be opened.
  Future<bool> openSettings() async {
    try {
      await ref.read(letterCameraRepositoryProvider).openSettings();
      return true;
    } on AppError {
      return false;
    }
  }
}
