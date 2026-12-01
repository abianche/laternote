/// Route locations. Nested paths give each child screen a back button to
/// its parent.
abstract final class Routes {
  static const home = '/';

  /// Home on the Sealed tab, e.g. right after sealing.
  static const sealed = '/?tab=sealed';
  static const compose = '/compose';
  static const composeReview = '/compose/review';
  static const settings = '/settings';
  static const privacy = '/settings/privacy';

  /// The tutorial replayed from Settings.
  static const tutorial = '/settings/tutorial';

  /// A released message, opened from the inbox or a notification.
  static String message(String id) => '/messages/$id';
}
