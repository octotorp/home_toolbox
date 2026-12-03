import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';

/// Сервіс моніторингу стабільності та звітів про збої Firebase Crashlytics
class CrashlyticsService {
  static final CrashlyticsService _instance = CrashlyticsService._internal();
  factory CrashlyticsService() => _instance;
  CrashlyticsService._internal();

  FirebaseCrashlytics? _crashlytics;
  bool _isAvailable = false;

  void initialize() {
    try {
      if (!kIsWeb &&
          (defaultTargetPlatform == TargetPlatform.android ||
              defaultTargetPlatform == TargetPlatform.iOS ||
              defaultTargetPlatform == TargetPlatform.macOS)) {
        _crashlytics = FirebaseCrashlytics.instance;
        _isAvailable = true;

        // Перехоплення помилок фреймворку Flutter
        FlutterError.onError = _crashlytics!.recordFlutterFatalError;

        // Перехоплення асинхронних необроблених помилок кореневого ізоляту
        PlatformDispatcher.instance.onError = (error, stack) {
          _crashlytics!.recordError(error, stack, fatal: true);
          return true;
        };

        debugPrint('[CrashlyticsService] Firebase Crashlytics успішно активовано');
      } else {
        // Fallback для платформ Web/Windows/Linux відповідно до вказівок методички
        debugPrint('[CrashlyticsService] Платформа $defaultTargetPlatform / Web: активовано уніфікований логер помилок Sentry/Console Fallback');
        _setupFallbackHandlers();
      }
    } catch (e) {
      debugPrint('[CrashlyticsService] Ініціалізація Crashlytics переведена в режим fallback: $e');
      _setupFallbackHandlers();
    }
  }

  void _setupFallbackHandlers() {
    FlutterError.onError = (FlutterErrorDetails details) {
      FlutterError.presentError(details);
      recordError(
        details.exception,
        details.stack,
        reason: 'FlutterError caught by framework handler: ${details.context}',
        fatal: false,
      );
    };

    PlatformDispatcher.instance.onError = (error, stack) {
      recordError(
        error,
        stack,
        reason: 'Uncaught platform dispatcher isolate error',
        fatal: true,
      );
      return true;
    };
  }

  /// Реєстрація помилки (fatal / non-fatal)
  Future<void> recordError(
    dynamic error,
    StackTrace? stackTrace, {
    String? reason,
    bool fatal = false,
  }) async {
    debugPrint('[Crashlytics Log] Type: ${fatal ? "FATAL" : "NON-FATAL"} | Reason: $reason | Error: $error');
    if (_isAvailable && _crashlytics != null) {
      try {
        await _crashlytics!.recordError(
          error,
          stackTrace,
          reason: reason,
          fatal: fatal,
        );
      } catch (e) {
        debugPrint('[Crashlytics record error failed]: $e');
      }
    }
  }

  /// Додавання користувацького діагностичного повідомлення до журналу сесії
  Future<void> log(String message) async {
    debugPrint('[Crashlytics Breadcrumb]: $message');
    if (_isAvailable && _crashlytics != null) {
      try {
        await _crashlytics!.log(message);
      } catch (_) {}
    }
  }

  /// Встановлення ідентифікатора користувача у звітах про збої
  Future<void> setUserIdentifier(String identifier) async {
    debugPrint('[Crashlytics] User Identifier set: $identifier');
    if (_isAvailable && _crashlytics != null) {
      try {
        await _crashlytics!.setUserIdentifier(identifier);
      } catch (_) {}
    }
  }

  /// Метод генерації тестової нефатальної та фатальної помилки для перевірки звітів у Firebase Console
  Future<void> simulateTestError({bool fatal = false}) async {
    await log('Користувач запустив діагностичний тест помилки через UI');
    try {
      throw StateError(
        'Тестовий виняток HomeToolboxCrashTestException: Перевірка надсилання звітів у Firebase Crashlytics [ЛР №4]',
      );
    } catch (e, stack) {
      await recordError(
        e,
        stack,
        reason: 'Тестова перевірка інтеграції Crashlytics для лабораторної роботи №4',
        fatal: fatal,
      );
    }
  }
}
