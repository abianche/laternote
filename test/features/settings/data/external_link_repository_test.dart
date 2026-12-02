import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:laternote/core/app_error.dart';
import 'package:laternote/features/settings/data/external_link_repository.dart';
import 'package:url_launcher/url_launcher.dart';

void main() {
  final url = Uri.parse('https://example.com');

  test('opens the link in the external browser', () async {
    final calls = <(Uri, LaunchMode)>[];
    final repository = ExternalLinkRepository((
      url, {
      mode = LaunchMode.platformDefault,
    }) async {
      calls.add((url, mode));
      return true;
    });

    await repository.open(url);

    expect(calls, [(url, LaunchMode.externalApplication)]);
  });

  test('throws LinkOpenError when nothing can open the link', () {
    final repository = ExternalLinkRepository(
      (
        url, {
        mode = LaunchMode.platformDefault,
      }) async => false,
    );

    expect(repository.open(url), throwsA(isA<LinkOpenError>()));
  });

  test('throws LinkOpenError when the plugin fails', () {
    final repository = ExternalLinkRepository(
      (
        url, {
        mode = LaunchMode.platformDefault,
      }) async => throw PlatformException(code: 'ACTIVITY_NOT_FOUND'),
    );

    expect(repository.open(url), throwsA(isA<LinkOpenError>()));
  });
}
