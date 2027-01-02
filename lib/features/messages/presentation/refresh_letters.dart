import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../application/inbox.dart';
import '../application/upcoming_messages.dart';

/// Reads the Inbox and Sealed again, for a pull on either: a letter that
/// leaves one shows up in the other.
Future<void> refreshLetters(WidgetRef ref) => Future.wait([
  ref.refresh(availableMessagesProvider.future),
  ref.refresh(upcomingMessagesProvider.future),
]);
