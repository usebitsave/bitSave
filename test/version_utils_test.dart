import 'package:flutter_test/flutter_test.dart';

import 'package:bitSave/core/utils/version_utils.dart';

void main() {
  group('isVersionBelow', () {
    test('returns false for equal versions', () {
      expect(isVersionBelow('1.0.0', '1.0.0'), isFalse);
      expect(isVersionBelow('2.4.1', '2.4.1'), isFalse);
    });

    test('compares each numeric part', () {
      expect(isVersionBelow('1.0.0', '1.0.1'), isTrue);
      expect(isVersionBelow('1.0.1', '1.1.0'), isTrue);
      expect(isVersionBelow('1.9.9', '2.0.0'), isTrue);
      expect(isVersionBelow('2.0.0', '1.9.9'), isFalse);
    });

    test('treats missing parts as zero', () {
      expect(isVersionBelow('1.2', '1.2.0'), isFalse);
      expect(isVersionBelow('1.2', '1.2.1'), isTrue);
    });

    test('ignores build and pre-release suffixes', () {
      expect(isVersionBelow('1.0.0+4', '1.0.0'), isFalse);
      expect(isVersionBelow('1.0.0+4', '1.0.1'), isTrue);
      expect(isVersionBelow('1.2.0-beta', '1.2.0'), isFalse);
    });

    test('treats non-numeric parts as zero instead of throwing', () {
      expect(isVersionBelow('dev', '1.0.0'), isTrue);
      expect(isVersionBelow('1.x.0', '1.0.0'), isFalse);
    });
  });
}
