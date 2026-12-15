import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/services/auth_service.dart';

enum AuthStatus { checking, signedOut, signingIn, signedIn }

class AuthState extends Equatable {
  const AuthState({
    this.status = AuthStatus.checking,
    this.account,
    this.error,
    this.firebaseConfigured = false,
    this.hasDeviceOwner = false,
  });

  final AuthStatus status;
  final OwnerAccount? account;
  final String? error;
  final bool firebaseConfigured;
  final bool hasDeviceOwner;

  AuthState copyWith({
    AuthStatus? status,
    OwnerAccount? account,
    String? error,
    bool? firebaseConfigured,
    bool? hasDeviceOwner,
    bool clearError = false,
  }) {
    return AuthState(
      status: status ?? this.status,
      account: account ?? this.account,
      error: clearError ? null : (error ?? this.error),
      firebaseConfigured: firebaseConfigured ?? this.firebaseConfigured,
      hasDeviceOwner: hasDeviceOwner ?? this.hasDeviceOwner,
    );
  }

  @override
  List<Object?> get props => <Object?>[status, account, error, firebaseConfigured, hasDeviceOwner];
}

sealed class AuthEvent {
  const AuthEvent();
}

class AuthStarted extends AuthEvent {
  const AuthStarted();
}

class AuthGoogleSignInRequested extends AuthEvent {
  const AuthGoogleSignInRequested();
}

class AuthDeviceOwnerSetupRequested extends AuthEvent {
  const AuthDeviceOwnerSetupRequested({required this.name, required this.email, required this.passcode});
  final String name;
  final String email;
  final String passcode;
}

class AuthDeviceOwnerUnlockRequested extends AuthEvent {
  const AuthDeviceOwnerUnlockRequested(this.passcode);
  final String passcode;
}

class AuthSignOutRequested extends AuthEvent {
  const AuthSignOutRequested();
}

class AuthErrorDismissed extends AuthEvent {
  const AuthErrorDismissed();
}

class AuthBloc extends Bloc<AuthEvent, AuthState> {
  AuthBloc(this._auth)
      : super(AuthState(
          firebaseConfigured: _auth.isFirebaseConfigured,
          hasDeviceOwner: _auth.hasDeviceOwner,
        )) {
    on<AuthStarted>(_onStarted);
    on<AuthGoogleSignInRequested>(_onGoogleSignIn);
    on<AuthDeviceOwnerSetupRequested>(_onSetup);
    on<AuthDeviceOwnerUnlockRequested>(_onUnlock);
    on<AuthSignOutRequested>(_onSignOut);
    on<AuthErrorDismissed>(_onErrorDismissed);
  }

  final AuthService _auth;

  void _onStarted(AuthStarted event, Emitter<AuthState> emit) {
    final OwnerAccount? account = _auth.currentAccount;
    emit(state.copyWith(
      status: account == null ? AuthStatus.signedOut : AuthStatus.signedIn,
      account: account,
      firebaseConfigured: _auth.isFirebaseConfigured,
      hasDeviceOwner: _auth.hasDeviceOwner,
    ));
  }

  Future<void> _onGoogleSignIn(AuthGoogleSignInRequested event, Emitter<AuthState> emit) async {
    emit(state.copyWith(status: AuthStatus.signingIn, clearError: true));
    try {
      final OwnerAccount account = await _auth.signInWithGoogle();
      emit(state.copyWith(status: AuthStatus.signedIn, account: account));
    } on AuthException catch (error) {
      emit(state.copyWith(status: AuthStatus.signedOut, error: error.message));
    } catch (_) {
      emit(state.copyWith(status: AuthStatus.signedOut, error: 'Sign-in failed. Please try again.'));
    }
  }

  Future<void> _onSetup(AuthDeviceOwnerSetupRequested event, Emitter<AuthState> emit) async {
    emit(state.copyWith(status: AuthStatus.signingIn, clearError: true));
    try {
      final OwnerAccount account = await _auth.registerDeviceOwner(
        name: event.name,
        email: event.email,
        passcode: event.passcode,
      );
      emit(state.copyWith(
        status: AuthStatus.signedIn,
        account: account,
        hasDeviceOwner: true,
      ));
    } on AuthException catch (error) {
      emit(state.copyWith(status: AuthStatus.signedOut, error: error.message));
    } catch (_) {
      emit(state.copyWith(status: AuthStatus.signedOut, error: 'Could not set up this phone.'));
    }
  }

  Future<void> _onUnlock(AuthDeviceOwnerUnlockRequested event, Emitter<AuthState> emit) async {
    emit(state.copyWith(status: AuthStatus.signingIn, clearError: true));
    try {
      final OwnerAccount account = await _auth.unlockDeviceOwner(event.passcode);
      emit(state.copyWith(status: AuthStatus.signedIn, account: account));
    } on AuthException catch (error) {
      emit(state.copyWith(status: AuthStatus.signedOut, error: error.message));
    } catch (_) {
      emit(state.copyWith(status: AuthStatus.signedOut, error: 'Could not unlock this phone.'));
    }
  }

  Future<void> _onSignOut(AuthSignOutRequested event, Emitter<AuthState> emit) async {
    await _auth.signOut();
    emit(state.copyWith(status: AuthStatus.signedOut, account: null, clearError: true));
  }

  void _onErrorDismissed(AuthErrorDismissed event, Emitter<AuthState> emit) {
    emit(state.copyWith(clearError: true));
  }
}
