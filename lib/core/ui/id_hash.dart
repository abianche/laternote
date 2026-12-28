/// A hash of [id] that is the same on every device and launch (32-bit
/// FNV-1a), to pick the look a letter keeps for good. It must never change.
int idHash(String id) {
  var hash = 0x811c9dc5;
  for (final unit in id.codeUnits) {
    hash = ((hash ^ unit) * 0x01000193) & 0xffffffff;
  }
  return hash;
}
