import 'dart:async';
import 'dart:typed_data';

import 'package:laternote/features/messages/data/opened_files_repository.dart';

/// In-memory [OpenedFilesRepository]: [open] is another app opening a file
/// with the running app, [pending] the file waiting to be taken (e.g. the
/// one that launched it), and [error] makes [take] throw.
class FakeOpenedFilesRepository implements OpenedFilesRepository {
  FakeOpenedFilesRepository({this.pending});

  final _opened = StreamController<void>.broadcast();
  Uint8List? pending;
  Object? error;
  int takes = 0;

  void open(Uint8List bytes) {
    pending = bytes;
    _opened.add(null);
  }

  @override
  Stream<void> get opened => _opened.stream;

  @override
  void fileOpened() => _opened.add(null);

  @override
  Future<Uint8List?> take() async {
    takes++;
    if (error case final error?) throw error;
    final bytes = pending;
    pending = null;
    return bytes;
  }

  @override
  void dispose() => unawaited(_opened.close());
}
