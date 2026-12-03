/// Конфігурація хмарного файлового сховища (завдання 8 та 9 ЛР №6).
///
/// Підтримує два варіанти роботи:
/// 1) Supabase Storage через REST API + Dio (варіант 8b — БЕЗКОШТОВНО, без привʼязки картки);
/// 2) Firebase Storage через firebase_storage SDK (варіант 8a — потребує тарифу Blaze у Firebase).
///
/// Щоб підключити свій Supabase-проєкт:
/// 1. Зареєструйтесь на https://supabase.com і створіть проєкт.
/// 2. У розділі Storage -> New bucket створіть публічний bucket з назвою "images".
/// 3. У налаштуваннях Project Settings -> API скопіюйте Project URL та anon/public key
///    і вставте нижче у змінні [supabaseUrl] та [supabaseAnonKey].
class StorageConfig {
  const StorageConfig._();

  /// Перемикач основного провайдера: false = Supabase Storage (Dio REST API),
  /// true = Firebase Storage SDK.
  static const bool useFirebaseStorage = false;

  /// URL вашого проєкту Supabase (наприклад: 'https://xyzcompany.supabase.co').
  static const String supabaseUrl = 'https://ermioinicxmfebppjrse.supabase.co';

  /// Public anon key вашого проєкту Supabase.
  static const String supabaseAnonKey = 'sb_publishable_XPqqURjXeXvzO-zsbKkuig_7MdvswY_';

  /// Назва bucket у Supabase Storage (згідно з методичкою — 'images').
  static const String supabaseBucket = 'images';

  static bool get isSupabaseConfigured =>
      supabaseUrl.trim().isNotEmpty &&
      supabaseAnonKey.trim().isNotEmpty &&
      !supabaseUrl.contains('YOUR_PROJECT');
}
