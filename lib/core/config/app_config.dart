import 'package:flutter/foundation.dart';

/// Середовища виконання застосунку (ЛР №7).
enum AppEnvironment { development, production }

/// Типізована конфігурація середовища для "Home Toolbox".
///
/// Підтримує два способи перемикання конфігурацій без редагування коду:
/// 1) Через `--dart-define-from-file=.env.dev` / `--dart-define-from-file=.env.prod`
///    (або окремі параметри `--dart-define=APP_ENV=...`);
/// 2) Через окремі точки входу `lib/main_dev.dart` та `lib/main_prod.dart`.
class AppConfig {
  final AppEnvironment environment;
  final String appEnv;
  final String appName;
  final String apiBaseUrl;
  final bool enableLogging;
  final bool showEnvBanner;

  const AppConfig({
    required this.environment,
    required this.appEnv,
    required this.appName,
    required this.apiBaseUrl,
    required this.enableLogging,
    required this.showEnvBanner,
  });

  bool get isDev => environment == AppEnvironment.development;
  bool get isProd => environment == AppEnvironment.production;

  /// Активна конфігурація поточного запуску.
  static AppConfig current = AppConfig.fromEnvironment();

  /// Зчитує параметри з `--dart-define` / `--dart-define-from-file`.
  factory AppConfig.fromEnvironment() {
    const rawEnv = String.fromEnvironment('APP_ENV', defaultValue: 'production');
    final isDevEnv = rawEnv.toLowerCase() == 'development' || rawEnv.toLowerCase() == 'dev';

    const rawName = String.fromEnvironment('APP_NAME', defaultValue: '');
    const rawApiUrl = String.fromEnvironment(
      'API_BASE_URL',
      defaultValue: 'https://home-toolbox-pvl-2026.firebaseapp.com',
    );
    const hasLoggingDefine = bool.hasEnvironment('ENABLE_LOGGING');
    const rawLogging = bool.fromEnvironment('ENABLE_LOGGING', defaultValue: false);
    const hasBannerDefine = bool.hasEnvironment('SHOW_ENV_BANNER');
    const rawBanner = bool.fromEnvironment('SHOW_ENV_BANNER', defaultValue: false);

    return AppConfig(
      environment: isDevEnv ? AppEnvironment.development : AppEnvironment.production,
      appEnv: isDevEnv ? 'development' : 'production',
      appName: rawName.isNotEmpty
          ? rawName
          : (isDevEnv ? 'Home Toolbox (DEV)' : 'Home Toolbox'),
      apiBaseUrl: rawApiUrl,
      enableLogging: hasLoggingDefine ? rawLogging : isDevEnv,
      showEnvBanner: hasBannerDefine ? rawBanner : isDevEnv,
    );
  }

  /// Пресет конфігурації для середовища розробки (dev).
  factory AppConfig.dev() => const AppConfig(
        environment: AppEnvironment.development,
        appEnv: 'development',
        appName: 'Home Toolbox (DEV)',
        apiBaseUrl: 'https://home-toolbox-pvl-2026.firebaseapp.com',
        enableLogging: true,
        showEnvBanner: true,
      );

  /// Пресет конфігурації для промислового середовища (prod).
  factory AppConfig.prod() => const AppConfig(
        environment: AppEnvironment.production,
        appEnv: 'production',
        appName: 'Home Toolbox',
        apiBaseUrl: 'https://home-toolbox-pvl-2026.firebaseapp.com',
        enableLogging: false,
        showEnvBanner: false,
      );

  /// Умовне логування: виводить повідомлення лише коли [enableLogging] == true.
  void log(String message) {
    if (enableLogging) {
      debugPrint('[$appEnv] $message');
    }
  }
}
