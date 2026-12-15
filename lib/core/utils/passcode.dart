import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';

/// Passcode hashing for the on-device owner account. A random salt per device
/// plus SHA-256 keeps the stored value useless on its own.
class Passcode {
  const Passcode._();

  static const int minLength = 4;
  static const int maxLength = 8;

  static String newSalt() {
    final Random random = Random.secure();
    final List<int> bytes = List<int>.generate(16, (_) => random.nextInt(256));
    return base64UrlEncode(bytes);
  }

  static String hash(String passcode, String salt) {
    return sha256.convert(utf8.encode('$salt:$passcode')).toString();
  }

  static bool matches({required String passcode, required String salt, required String hash}) {
    return hash == Passcode.hash(passcode, salt);
  }

  static String? validate(String? value) {
    final String text = (value ?? '').trim();
    if (text.length < minLength) return 'Use at least $minLength digits.';
    if (text.length > maxLength) return 'Use at most $maxLength digits.';
    if (!RegExp(r'^[0-9]+$').hasMatch(text)) return 'Digits only.';
    return null;
  }
}
