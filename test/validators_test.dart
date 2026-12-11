import 'package:flutter_test/flutter_test.dart';
import 'package:remoteward_feedback/core/utils/validators.dart';

void main() {
  group('Validators.name', () {
    test('rejects empty and one letter names', () {
      expect(Validators.name(''), isNotNull);
      expect(Validators.name('A'), isNotNull);
    });

    test('accepts a normal name', () {
      expect(Validators.name('Alex Rivera'), isNull);
    });
  });

  group('Validators.email', () {
    test('rejects malformed addresses', () {
      expect(Validators.email('not-an-email'), isNotNull);
      expect(Validators.email('a@b'), isNotNull);
    });

    test('accepts a normal address', () {
      expect(Validators.email('alex.rivera@example.com'), isNull);
    });
  });

  group('Validators.contact', () {
    test('accepts indian and international formats', () {
      expect(Validators.contact('+1 202 555 0143'), isNull);
      expect(Validators.contact('2025550143'), isNull);
    });

    test('rejects short input', () {
      expect(Validators.contact('123'), isNotNull);
    });
  });

  group('Validators.description', () {
    test('rejects a one word report', () {
      expect(Validators.description('crash'), isNotNull);
    });

    test('accepts a detailed report', () {
      expect(Validators.description('Export closes the app after the fingerprint prompt.'), isNull);
    });
  });
}
