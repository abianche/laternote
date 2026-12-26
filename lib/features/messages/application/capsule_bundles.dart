import '../data/capsule.dart';

/// A row of a list of letters: one letter, or a capsule's letters together.
sealed class ListEntry<T> {
  const ListEntry();
}

final class LetterEntry<T> extends ListEntry<T> {
  const LetterEntry(this.letter);

  final T letter;
}

final class CapsuleEntry<T> extends ListEntry<T> {
  const CapsuleEntry(this.capsule, this.letters);

  final Capsule capsule;

  /// Never empty, in the list's order.
  final List<T> letters;
}

/// [letters] with those of each capsule bundled where its first one is.
List<ListEntry<T>> bundleCapsules<T>(
  Iterable<T> letters,
  Capsule? Function(T letter) capsuleOf,
) {
  final entries = <ListEntry<T>>[];
  final bundles = <String, CapsuleEntry<T>>{};
  for (final letter in letters) {
    final capsule = capsuleOf(letter);
    if (capsule == null) {
      entries.add(LetterEntry(letter));
    } else if (bundles[capsule.id] case final bundle?) {
      bundle.letters.add(letter);
    } else {
      entries.add(bundles[capsule.id] = CapsuleEntry(capsule, [letter]));
    }
  }
  return entries;
}
