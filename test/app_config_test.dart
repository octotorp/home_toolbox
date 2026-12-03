import 'package:flutter_test/flutter_test.dart';
import 'package:home_toolbox/core/config/app_config.dart';

void main() {
  group('AppConfig Multi-Environment Tests (Lab 7)', () {
    test('AppConfig.dev() має параметри середовища розробки', () {
      final config = AppConfig.dev();

      expect(config.environment, AppEnvironment.development);
      expect(config.appEnv, 'development');
      expect(config.appName, 'Home Toolbox (DEV)');
      expect(config.enableLogging, isTrue);
      expect(config.showEnvBanner, isTrue);
      expect(config.isDev, isTrue);
      expect(config.isProd, isFalse);
      expect(config.apiBaseUrl, isNotEmpty);
    });

    test('AppConfig.prod() має параметри промислового середовища', () {
      final config = AppConfig.prod();

      expect(config.environment, AppEnvironment.production);
      expect(config.appEnv, 'production');
      expect(config.appName, 'Home Toolbox');
      expect(config.enableLogging, isFalse);
      expect(config.showEnvBanner, isFalse);
      expect(config.isDev, isFalse);
      expect(config.isProd, isTrue);
      expect(config.apiBaseUrl, isNotEmpty);
    });

    test('Конфігурації dev та prod відрізняються між собою', () {
      final dev = AppConfig.dev();
      final prod = AppConfig.prod();

      expect(dev.appEnv, isNot(equals(prod.appEnv)));
      expect(dev.appName, isNot(equals(prod.appName)));
      expect(dev.enableLogging, isNot(equals(prod.enableLogging)));
      expect(dev.showEnvBanner, isNot(equals(prod.showEnvBanner)));
    });
  });
}
