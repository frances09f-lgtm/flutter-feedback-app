import 'package:flutter_test/flutter_test.dart';
import 'package:remoteward_feedback/core/utils/passcode.dart';

void main() {
  test('a passcode verifies against its own hash', () {
    final String salt = Passcode.newSalt();
    final String hash = Passcode.hash('4821', salt);
    expect(Passcode.matches(passcode: '4821', salt: salt, hash: hash), isTrue);
    expect(Passcode.matches(passcode: '4822', salt: salt, hash: hash), isFalse);
  });

  test('the same passcode hashes differently on another device', () {
    final String first = Passcode.hash('1234', Passcode.newSalt());
    final String second = Passcode.hash('1234', Passcode.newSalt());
    expect(first, isNot(second));
  });

  test('validation accepts 4 to 8 digits and rejects the rest', () {
    expect(Passcode.validate('1234'), isNull);
    expect(Passcode.validate('12345678'), isNull);
    expect(Passcode.validate('123'), isNotNull);
    expect(Passcode.validate('123456789'), isNotNull);
    expect(Passcode.validate('12ab'), isNotNull);
  });
}
