import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/foundation.dart';

/// Сервіс аналітики Firebase Analytics для відстеження подій користувача в "Home Toolbox"
class AnalyticsService {
  static final AnalyticsService _instance = AnalyticsService._internal();
  factory AnalyticsService() => _instance;
  AnalyticsService._internal();

  FirebaseAnalytics? _analytics;
  bool _isInitialized = false;

  void initialize() {
    try {
      _analytics = FirebaseAnalytics.instance;
      _isInitialized = true;
      debugPrint('[AnalyticsService] Firebase Analytics успішно ініціалізовано');
    } catch (e) {
      debugPrint('[AnalyticsService] Платформа не підтримує нативний Firebase Analytics або SDK недоступний: $e');
      _isInitialized = false;
    }
  }

  /// Спостерігач навігації для автоматичного відстеження екранів
  FirebaseAnalyticsObserver? get analyticsObserver {
    if (_isInitialized && _analytics != null) {
      return FirebaseAnalyticsObserver(analytics: _analytics!);
    }
    return null;
  }

  /// Реєстрація події входу користувача (logLogin)
  Future<void> logLogin({String method = 'email/password'}) async {
    debugPrint('[Analytics] Event: login, method: $method');
    if (!_isInitialized || _analytics == null) return;
    try {
      await _analytics!.logLogin(loginMethod: method);
    } catch (e) {
      debugPrint('[Analytics Error]: $e');
    }
  }

  /// Реєстрація події успішної реєстрації (logSignUp)
  Future<void> logSignUp({String method = 'email/password'}) async {
    debugPrint('[Analytics] Event: sign_up, method: $method');
    if (!_isInitialized || _analytics == null) return;
    try {
      await _analytics!.logSignUp(signUpMethod: method);
    } catch (e) {
      debugPrint('[Analytics Error]: $e');
    }
  }

  /// Реєстрація перегляду екрана (logScreenView)
  Future<void> logScreenView({required String screenName, String? screenClass}) async {
    debugPrint('[Analytics] ScreenView: $screenName');
    if (!_isInitialized || _analytics == null) return;
    try {
      await _analytics!.logScreenView(
        screenName: screenName,
        screenClass: screenClass ?? screenName,
      );
    } catch (e) {
      debugPrint('[Analytics Error]: $e');
    }
  }

  /// Реєстрація довільної бізнес-події (logEvent)
  Future<void> logEvent({
    required String name,
    Map<String, Object>? parameters,
  }) async {
    debugPrint('[Analytics] Custom Event: $name, parameters: $parameters');
    if (!_isInitialized || _analytics == null) return;
    try {
      await _analytics!.logEvent(
        name: name,
        parameters: parameters,
      );
    } catch (e) {
      debugPrint('[Analytics Error]: $e');
    }
  }

  /// Реєстрація операції з інструментом (видача, повернення, редагування)
  Future<void> logToolAction({
    required String action,
    required String toolName,
    String? category,
  }) async {
    await logEvent(
      name: 'tool_action',
      parameters: {
        'action_type': action,
        'tool_name': toolName,
        'category': category ?? 'general',
        'timestamp': DateTime.now().toIso8601String(),
      },
    );
  }
}
