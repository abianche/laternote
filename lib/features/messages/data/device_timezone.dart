import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/app_error.dart';

part 'device_timezone.g.dart';

/// The device's IANA time zone (e.g. `Europe/Rome`). Local [DateTime]s are
/// in this zone, so `toUtc()` gives the matching instant.
@Riverpod(keepAlive: true)
Future<String> deviceTimezone(Ref ref) async {
  try {
    return (await FlutterTimezone.getLocalTimezone()).identifier;
  } on Exception {
    throw const UnexpectedError();
  }
}
