import 'package:flutter_test/flutter_test.dart';
import 'package:laternote/features/messages/application/capsule_bundles.dart';
import 'package:laternote/features/messages/data/capsule.dart';

void main() {
  test('bundles each capsule where its first letter is', () {
    const wedding = (id: 'w', name: 'Party');
    const birthday = (id: 'b', name: 'Party');
    const letters = <(String, Capsule?)>[
      ('1', null),
      ('2', wedding),
      ('3', birthday),
      ('4', null),
      ('5', wedding),
    ];

    final rows = [
      for (final entry in bundleCapsules(letters, (l) => l.$2))
        switch (entry) {
          LetterEntry(:final letter) => letter.$1,
          CapsuleEntry(:final capsule, :final letters) =>
            '${capsule.id}:${letters.map((l) => l.$1).join()}',
        },
    ];

    expect(rows, ['1', 'w:25', 'b:3', '4']);
  });
}
