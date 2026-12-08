final _uuid = RegExp(
  r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$',
  caseSensitive: false,
);

/// Whether [value] can be a letter's ID: a UUID. Notification IDs are derived
/// from it.
bool isLetterId(String value) => _uuid.hasMatch(value);
