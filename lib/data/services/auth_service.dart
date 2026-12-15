import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../core/utils/passcode.dart';
import '../local/device_owner_store.dart';

/// The signed-in device owner.
class OwnerAccount {
  const OwnerAccount({
    required this.email,
    this.displayName,
    this.isDeviceOwner = false,
  });

  final String email;
  final String? displayName;

  /// True when the account was created on this phone rather than through
  /// Firebase, which is the path used until a Firebase config is added.
  final bool isDeviceOwner;

  String get label => displayName?.trim().isNotEmpty == true ? displayName! : email;
}

class AuthException implements Exception {
  AuthException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Two ways in, same owner gate behind them.
///
/// 1. Google sign-in through Firebase Authentication, used as soon as
///    google-services.json is present in android/app/.
/// 2. A device owner registered on the phone itself: name, email and a
///    passcode, stored as a salted hash in SQLite. This keeps the app usable
///    (and the owner-only export real) before a Firebase project exists.
class AuthService {
  AuthService({required this.ownerStore});

  final DeviceOwnerStore ownerStore;

  bool _firebaseReady = false;
  bool _googleInitialised = false;
  OwnerAccount? _deviceOwner;
  bool _hasDeviceOwner = false;

  bool get isFirebaseConfigured => _firebaseReady;

  bool get hasDeviceOwner => _hasDeviceOwner;

  Future<bool> initialize() async {
    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp();
      }
      _firebaseReady = true;
    } catch (_) {
      _firebaseReady = false;
    }
    try {
      final DeviceOwnerRecord? record = await ownerStore.read();
      _hasDeviceOwner = record != null;
    } catch (_) {
      _hasDeviceOwner = false;
    }
    return _firebaseReady;
  }

  OwnerAccount? get currentAccount {
    final OwnerAccount? local = _deviceOwner;
    if (local != null) return local;
    if (!_firebaseReady) return null;
    final User? user = FirebaseAuth.instance.currentUser;
    if (user == null) return null;
    return OwnerAccount(email: user.email ?? 'unknown', displayName: user.displayName);
  }

  Future<OwnerAccount> signInWithGoogle() async {
    if (!_firebaseReady) {
      throw AuthException(
        'Google sign-in needs a Firebase project. Add google-services.json and rebuild.',
      );
    }
    try {
      final GoogleSignIn googleSignIn = GoogleSignIn.instance;
      if (!_googleInitialised) {
        await googleSignIn.initialize();
        _googleInitialised = true;
      }
      final GoogleSignInAccount account = await googleSignIn.authenticate();
      final String? idToken = account.authentication.idToken;
      if (idToken == null) {
        throw AuthException('Google did not return an ID token for this account.');
      }
      final AuthCredential credential = GoogleAuthProvider.credential(idToken: idToken);
      final UserCredential result = await FirebaseAuth.instance.signInWithCredential(credential);
      final User? user = result.user;
      if (user == null) {
        throw AuthException('Sign-in did not complete. Please try again.');
      }
      return OwnerAccount(
        email: user.email ?? account.email,
        displayName: user.displayName ?? account.displayName,
      );
    } on AuthException {
      rethrow;
    } on GoogleSignInException catch (error) {
      if (error.code == GoogleSignInExceptionCode.canceled) {
        throw AuthException('Sign-in cancelled.');
      }
      throw AuthException('Google sign-in failed: ${error.description ?? error.code.name}');
    } on FirebaseAuthException catch (error) {
      throw AuthException(error.message ?? 'Firebase rejected the sign-in.');
    }
  }

  /// Creates the owner on this phone. Fails if one already exists.
  Future<OwnerAccount> registerDeviceOwner({
    required String name,
    required String email,
    required String passcode,
  }) async {
    if (await ownerStore.read() != null) {
      throw AuthException('This phone already has an owner. Unlock it instead.');
    }
    final String salt = Passcode.newSalt();
    await ownerStore.save(DeviceOwnerRecord(
      name: name.trim(),
      email: email.trim(),
      passcodeHash: Passcode.hash(passcode, salt),
      salt: salt,
    ));
    _hasDeviceOwner = true;
    final OwnerAccount account = OwnerAccount(
      email: email.trim(),
      displayName: name.trim(),
      isDeviceOwner: true,
    );
    _deviceOwner = account;
    return account;
  }

  Future<OwnerAccount> unlockDeviceOwner(String passcode) async {
    final DeviceOwnerRecord? record = await ownerStore.read();
    if (record == null) {
      throw AuthException('No owner on this phone yet. Set one up first.');
    }
    if (!Passcode.matches(passcode: passcode.trim(), salt: record.salt, hash: record.passcodeHash)) {
      throw AuthException('That passcode is not right.');
    }
    final OwnerAccount account = OwnerAccount(
      email: record.email,
      displayName: record.name,
      isDeviceOwner: true,
    );
    _deviceOwner = account;
    return account;
  }

  Future<void> signOut() async {
    _deviceOwner = null;
    if (!_firebaseReady) return;
    try {
      await GoogleSignIn.instance.signOut();
    } catch (_) {
      // Nothing to sign out of on the Google side.
    }
    await FirebaseAuth.instance.signOut();
  }
}
