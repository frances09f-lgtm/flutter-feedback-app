import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:google_sign_in/google_sign_in.dart';

/// The signed-in device owner.
class OwnerAccount {
  const OwnerAccount({required this.email, this.displayName, this.isPreview = false});

  final String email;
  final String? displayName;
  final bool isPreview;

  String get label => displayName?.trim().isNotEmpty == true ? displayName! : email;
}

class AuthException implements Exception {
  AuthException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Google sign-in through Firebase Authentication.
///
/// The Firebase config (google-services.json) is optional at build time so the
/// project can be compiled and reviewed before a Firebase project exists. When
/// it is missing, [isFirebaseConfigured] is false and the app offers a clearly
/// labelled local preview session instead of failing at the login screen.
class AuthService {
  bool _firebaseReady = false;
  bool _googleInitialised = false;
  OwnerAccount? _previewAccount;

  bool get isFirebaseConfigured => _firebaseReady;

  Future<bool> initialize() async {
    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp();
      }
      _firebaseReady = true;
    } catch (_) {
      _firebaseReady = false;
    }
    return _firebaseReady;
  }

  OwnerAccount? get currentAccount {
    final OwnerAccount? preview = _previewAccount;
    if (preview != null) return preview;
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

  /// Local session used only while Firebase is not configured, so the rest of
  /// the app can be reviewed on device.
  OwnerAccount signInAsPreview() {
    _previewAccount = const OwnerAccount(
      email: 'preview.device.owner@local',
      displayName: 'Preview owner',
      isPreview: true,
    );
    return _previewAccount!;
  }

  Future<void> signOut() async {
    _previewAccount = null;
    if (!_firebaseReady) return;
    try {
      await GoogleSignIn.instance.signOut();
    } catch (_) {
      // Nothing to sign out of on the Google side.
    }
    await FirebaseAuth.instance.signOut();
  }
}
