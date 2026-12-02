import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/app_error.dart';

part 'external_link_repository.g.dart';

/// Signature of `url_launcher`'s [launchUrl], injectable for tests.
typedef UrlLauncher = Future<bool> Function(Uri url, {LaunchMode mode});

/// Opens web links outside the app, only when the user asks.
class ExternalLinkRepository {
  ExternalLinkRepository(this._launch);

  final UrlLauncher _launch;

  /// Opens [url] in the external browser; throws [LinkOpenError] if it can't.
  Future<void> open(Uri url) async {
    final bool opened;
    try {
      opened = await _launch(url, mode: LaunchMode.externalApplication);
    } on Object {
      throw const LinkOpenError();
    }
    if (!opened) throw const LinkOpenError();
  }
}

@Riverpod(keepAlive: true)
ExternalLinkRepository externalLinkRepository(Ref ref) =>
    ExternalLinkRepository(
      (url, {mode = LaunchMode.platformDefault}) => launchUrl(url, mode: mode),
    );
