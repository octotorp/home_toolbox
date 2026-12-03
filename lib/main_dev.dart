import 'core/config/app_config.dart';
import 'main.dart';

/// Точка входу для середовища розробки (development).
/// Запуск: `flutter run -d chrome -t lib/main_dev.dart`
Future<void> main() async {
  await bootstrapApp(config: AppConfig.dev());
}
