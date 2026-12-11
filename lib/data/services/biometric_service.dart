import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';

class BiometricResult {
  const BiometricResult(this.success, [this.message]);
  final bool success;
  final String? message;
}

/// Owner gate in front of the export. Uses the device biometric prompt and
/// falls back to the device PIN / pattern / password.
class BiometricService {
  BiometricService({LocalAuthentication? auth}) : _auth = auth ?? LocalAuthentication();

  final LocalAuthentication _auth;

  Future<BiometricResult> authenticate({
    String reason = 'Confirm it is you before exporting feedback',
  }) async {
    try {
      final bool supported = await _auth.isDeviceSupported();
      if (!supported) {
        return const BiometricResult(
          false,
          'Set up a screen lock or fingerprint on this device to export.',
        );
      }
      final bool ok = await _auth.authenticate(
        localizedReason: reason,
        biometricOnly: false,
        persistAcrossBackgrounding: true,
      );
      if (ok) return const BiometricResult(true);
      return const BiometricResult(false, 'Authentication was cancelled.');
    } on PlatformException catch (error) {
      return BiometricResult(false, error.message ?? 'Authentication failed.');
    }
  }
}
