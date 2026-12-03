import 'core/config/app_config.dart';
import 'main.dart';

/// Точка входу для промислового середовища (production).
/// Запуск: `flutter run -d chrome -t lib/main_prod.dart`
Future<void> main() async {
  await bootstrapApp(config: AppConfig.prod());
}
