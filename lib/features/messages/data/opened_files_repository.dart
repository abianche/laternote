import 'dart:async';

import 'package:flutter/services.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/app_error.dart';
import 'letters_file.dart';
import 'opened_files_api.g.dart';

part 'opened_files_repository.g.dart';

/// The only place that talks to the native code receiving letter files
/// other apps open with Laternote (`pigeons/opened_files.dart`). Failures
/// are rethrown as [AppError]s.
class OpenedFilesRepository implements OpenedFilesFlutterApi {
  OpenedFilesRepository(this._host) {
    OpenedFilesFlutterApi.setUp(this);
  }

  final OpenedFilesHostApi _host;
  final _opened = StreamController<void>.broadcast();

  /// Fires when a file is opened while the app runs; [take] reads it.
  Stream<void> get opened => _opened.stream;

  @override
  void fileOpened() => _opened.add(null);

  /// The content of the file last opened with the app, which is then
  /// forgotten, or null when there is none. A file over [maxGiftBytes] is
  /// refused unread, and so is one that points into the app's own storage.
  Future<Uint8List?> take() async {
    try {
      return await _host.takeOpenedFile(maxGiftBytes);
    } on PlatformException catch (e) {
      throw switch (e.code) {
        'too_large' || 'refused_address' => const InvalidLetterFileError(),
        'own_file' => const OwnLetterFileError(),
        _ => const UnexpectedError(),
      };
    }
  }

  void dispose() {
    OpenedFilesFlutterApi.setUp(null);
    unawaited(_opened.close());
  }
}

@Riverpod(keepAlive: true)
OpenedFilesRepository openedFilesRepository(Ref ref) {
  final repository = OpenedFilesRepository(OpenedFilesHostApi());
  ref.onDispose(repository.dispose);
  return repository;
}
