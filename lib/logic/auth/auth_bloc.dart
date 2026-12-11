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
  });

  final AuthStatus status;
  final OwnerAccount? account;
  final String? error;
  final bool firebaseConfigured;

  AuthState copyWith({
    AuthStatus? status,
    OwnerAccount? account,
    String? error,
    bool? firebaseConfigured,
    bool clearError = false,
  }) {
    return AuthState(
      status: status ?? this.status,
      account: account ?? this.account,
      error: clearError ? null : (error ?? this.error),
      firebaseConfigured: firebaseConfigured ?? this.firebaseConfigured,
    );
  }

  @override
  List<Object?> get props => <Object?>[status, account, error, firebaseConfigured];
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

class AuthPreviewRequested extends AuthEvent {
  const AuthPreviewRequested();
}

class AuthSignOutRequested extends AuthEvent {
  const AuthSignOutRequested();
}

class AuthErrorDismissed extends AuthEvent {
  const AuthErrorDismissed();
}

class AuthBloc extends Bloc<AuthEvent, AuthState> {
  AuthBloc(this._auth)
      : super(AuthState(firebaseConfigured: _auth.isFirebaseConfigured)) {
    on<AuthStarted>(_onStarted);
    on<AuthGoogleSignInRequested>(_onGoogleSignIn);
    on<AuthPreviewRequested>(_onPreview);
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
    ));
  }

  Future<void> _onGoogleSignIn(
    AuthGoogleSignInRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(state.copyWith(status: AuthStatus.signingIn, clearError: true));
    try {
      final OwnerAccount account = await _auth.signInWithGoogle();
      emit(state.copyWith(status: AuthStatus.signedIn, account: account));
    } on AuthException catch (error) {
      emit(state.copyWith(status: AuthStatus.signedOut, error: error.message));
    } catch (error) {
      emit(state.copyWith(status: AuthStatus.signedOut, error: 'Sign-in failed. Please try again.'));
    }
  }

  void _onPreview(AuthPreviewRequested event, Emitter<AuthState> emit) {
    final OwnerAccount account = _auth.signInAsPreview();
    emit(state.copyWith(status: AuthStatus.signedIn, account: account, clearError: true));
  }

  Future<void> _onSignOut(AuthSignOutRequested event, Emitter<AuthState> emit) async {
    await _auth.signOut();
    emit(state.copyWith(status: AuthStatus.signedOut, account: null, clearError: true));
  }

  void _onErrorDismissed(AuthErrorDismissed event, Emitter<AuthState> emit) {
    emit(state.copyWith(clearError: true));
  }
}
