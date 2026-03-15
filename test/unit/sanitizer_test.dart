import 'package:flutter_test/flutter_test.dart';
import 'package:really/utils/sanitizer.dart';

void main() {
  group('Sanitizer Tests', () {
    test('sanitize should remove control characters and trim', () {
      expect(Sanitizer.sanitize('  hello\x00world  '), 'helloworld');
      expect(Sanitizer.sanitize('test\x1Fstring'), 'teststring');
    });

    test('sanitizeMap should recursively sanitize strings', () {
      final input = {
        'name': '  John \x00 Doe ',
        'info': {
          'bio': 'Test \x01 Bio',
          'age': 30,
        },
        'tags': ['tag1', 'tag2'],
      };

      final expected = {
        'name': 'John Doe',
        'info': {
          'bio': 'Test Bio',
          'age': 30,
        },
        'tags': ['tag1', 'tag2'],
      };

      expect(Sanitizer.sanitizeMap(input), expected);
    });
  });
}
