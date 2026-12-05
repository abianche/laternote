import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/app_error.dart';
import '../data/install_repository.dart';

part 'install_ready.g.dart';

/// Completes once a fresh install has been cleaned up. Must finish before
/// anything reads secure storage. A failed check never keeps the app from
/// starting.
@Riverpod(keepAlive: true)
Future<void> installReady(Ref ref) async {
  try {
    await ref.watch(installRepositoryProvider).prepare();
  } on AppError {
    // Start anyway: at worst the old draft and flags stay.
  }
}
