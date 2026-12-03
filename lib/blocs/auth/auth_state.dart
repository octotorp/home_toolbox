import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

@immutable
abstract class AuthState {
  const AuthState();
}

class AuthInitial extends AuthState {
  const AuthInitial();
}

class AuthLoading extends AuthState {
  const AuthLoading();
}

class AuthAuthenticated extends AuthState {
  final User? firebaseUser;
  final String? jwtToken;
  final String displayName;
  final String email;

  const AuthAuthenticated({
    this.firebaseUser,
    this.jwtToken,
    required this.displayName,
    required this.email,
  });
}

class AuthUnauthenticated extends AuthState {
  const AuthUnauthenticated();
}

class AuthFailure extends AuthState {
  final String errorMessage;

  const AuthFailure(this.errorMessage);
}

class AuthPasswordResetSent extends AuthState {
  final String message;

  const AuthPasswordResetSent(this.message);
}
