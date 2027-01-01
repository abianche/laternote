import 'package:flutter/services.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'flavor.g.dart';

/// Whether this is a build of the `development` flavor. False in production
/// and when the app is built with no flavor, as in tests.
@Riverpod(keepAlive: true)
bool isDevelopment(Ref ref) => appFlavor == 'development';
