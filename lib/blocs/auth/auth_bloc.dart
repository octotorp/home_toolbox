import 'package:equatable/equatable.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../repositories/auth_repository.dart';
import '../../services/analytics_service.dart';

// ---------- Події ----------
sealed class AuthEvent extends Equatable {
  const AuthEvent();
  @override
  List<Object?> get props => [];
}

/// Підписка на authStateChanges (відновлення сесії при запуску).
class AuthStarted extends AuthEvent {
  const AuthStarted();
}

class AuthLoginSubmitted extends AuthEvent {
  final String email;
  final String password;
  const AuthLoginSubmitted(this.email, this.password);
  @override
  List<Object?> get props => [email, password];
}

class AuthRegisterSubmitted extends AuthEvent {
  final String displayName;
  final String email;
  final String password;
  const AuthRegisterSubmitted(this.displayName, this.email, this.password);
  @override
  List<Object?> get props => [displayName, email, password];
}

class AuthGoogleRequested extends AuthEvent {
  const AuthGoogleRequested();
}

class AuthPasswordResetRequested extends AuthEvent {
  final String email;
  const AuthPasswordResetRequested(this.email);
  @override
  List<Object?> get props => [email];
}

class AuthLogoutRequested extends AuthEvent {
  const AuthLogoutRequested();
}

// ---------- Стан ----------
enum AuthStatus {
  initial,
  loading,
  authenticated,
  unauthenticated,
  failure,
  resetEmailSent,
}

class AuthState extends Equatable {
  final AuthStatus status;
  final User? user;
  final String? message;

  const AuthState._(this.status, {this.user, this.message});

  const AuthState.initial() : this._(AuthStatus.initial);
  const AuthState.loading() : this._(AuthStatus.loading);
  const AuthState.unauthenticated() : this._(AuthStatus.unauthenticated);
  const AuthState.authenticated(User user)
      : this._(AuthStatus.authenticated, user: user);
  const AuthState.failure(String message)
      : this._(AuthStatus.failure, message: message);
  const AuthState.resetEmailSent(String email)
      : this._(AuthStatus.resetEmailSent, message: email);

  bool get isLoading => status == AuthStatus.loading;

  @override
  List<Object?> get props => [status, user?.uid, message];
}

// ---------- BLoC ----------
class AuthBloc extends Bloc<AuthEvent, AuthState> {
  AuthBloc(this._repository) : super(const AuthState.initial()) {
    on<AuthStarted>(_onStarted);
    on<AuthLoginSubmitted>(_onLogin);
    on<AuthRegisterSubmitted>(_onRegister);
    on<AuthGoogleRequested>(_onGoogle);
    on<AuthPasswordResetRequested>(_onReset);
    on<AuthLogoutRequested>(_onLogout);
  }

  final AuthRepository _repository;

  Future<void> _onStarted(AuthStarted event, Emitter<AuthState> emit) async {
    final current = _repository.currentUser;
    emit(current != null
        ? AuthState.authenticated(current)
        : const AuthState.unauthenticated());

    // Слухаємо Firebase: вхід, вихід, завершення сесії на іншому пристрої.
    await emit.onEach<User?>(
      _repository.authStateChanges,
      onData: (user) => emit(user != null
          ? AuthState.authenticated(user)
          : const AuthState.unauthenticated()),
    );
  }

  Future<void> _onLogin(AuthLoginSubmitted e, Emitter<AuthState> emit) {
    return _run(emit, () async {
      await _repository.signIn(email: e.email, password: e.password);
      await AnalyticsService().logLogin(method: 'email/password');
    });
  }

  Future<void> _onRegister(AuthRegisterSubmitted e, Emitter<AuthState> emit) {
    return _run(emit, () async {
      await _repository.signUp(
        email: e.email,
        password: e.password,
        displayName: e.displayName,
      );
      await AnalyticsService().logSignUp(method: 'email/password');
    });
  }

  Future<void> _onGoogle(AuthGoogleRequested e, Emitter<AuthState> emit) {
    return _run(emit, () async {
      await _repository.signInWithGoogle();
      await AnalyticsService().logLogin(method: 'google');
    });
  }

  Future<void> _onReset(
      AuthPasswordResetRequested e, Emitter<AuthState> emit) async {
    emit(const AuthState.loading());
    try {
      await _repository.sendPasswordResetEmail(e.email);
      emit(AuthState.resetEmailSent(e.email));
    } on AuthException catch (ex) {
      emit(AuthState.failure(ex.message));
    } catch (_) {
      emit(const AuthState.failure('Не вдалося надіслати лист. Спробуйте пізніше.'));
    }
  }

  Future<void> _onLogout(AuthLogoutRequested e, Emitter<AuthState> emit) async {
    await _repository.signOut();
    emit(const AuthState.unauthenticated());
  }

  /// Спільна обгортка: loading -> виконання -> authenticated | failure.
  Future<void> _run(Emitter<AuthState> emit, Future<void> Function() action) async {
    emit(const AuthState.loading());
    try {
      await action();
      final user = _repository.currentUser;
      emit(user != null
          ? AuthState.authenticated(user)
          : const AuthState.unauthenticated());
    } on AuthException catch (ex) {
      emit(AuthState.failure(ex.message));
    } catch (_) {
      emit(const AuthState.failure('Сталася непередбачена помилка. Спробуйте пізніше.'));
    }
  }
}
