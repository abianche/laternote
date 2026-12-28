import 'package:flutter_test/flutter_test.dart';
import 'package:laternote/core/ui/yarn_needle.dart';

void main() {
  for (final length in [49.0, 52.0]) {
    final needle = YarnNeedle.shape(length);

    test('a needle of $length is slim and keeps to its length', () {
      final bounds = needle.getBounds();
      expect(bounds.left, closeTo(0, 0.1));
      expect(bounds.right, closeTo(length, 0.1));
      expect(bounds.height, lessThan(9.5));
    });

    test('a needle of $length has an open eye', () {
      expect(needle.contains(const Offset(YarnNeedle.eye, 0)), isFalse);
      // Closed all around it.
      for (final edge in const [
        Offset(YarnNeedle.eye, -3.3),
        Offset(YarnNeedle.eye, 3.3),
        Offset(2, 0),
        Offset(YarnNeedle.eye + 9, 0),
      ]) {
        expect(needle.contains(edge), isTrue, reason: '$edge');
      }
    });

    test('a needle of $length has a blunt tip', () {
      for (final y in [-1.5, 1.5]) {
        expect(needle.contains(Offset(length - 1.5, y)), isTrue);
      }
    });
  }
}
