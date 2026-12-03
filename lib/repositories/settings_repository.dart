import 'package:shared_preferences/shared_preferences.dart';

/// Локальне сховище налаштувань застосунку (key-value) на SharedPreferences.
/// Токен авторизації окремо не зберігається: сесію відновлює Firebase Auth.
class SettingsRepository {
  SettingsRepository._(this._prefs);

  final SharedPreferences? _prefs;
  final Map<String, Object> _fallback = {}; // для тестів/збою плагіна

  static const _kPush = 'push_enabled';
  static const _kSort = 'tools_sort';
  static const _kCategory = 'tools_category';
  static const _kEmail = 'last_email';

  static Future<SettingsRepository> create() async {
    try {
      return SettingsRepository._(await SharedPreferences.getInstance());
    } catch (_) {
      return SettingsRepository._(null);
    }
  }

  factory SettingsRepository.memory() => SettingsRepository._(null);

  bool get pushEnabled => _read<bool>(_kPush) ?? true;
  String get toolsSort => _read<String>(_kSort) ?? 'nameAsc';
  String get toolsCategory => _read<String>(_kCategory) ?? 'Усі';
  String? get lastEmail => _read<String>(_kEmail);

  Future<void> setPushEnabled(bool value) => _write(_kPush, value);
  Future<void> setToolsSort(String value) => _write(_kSort, value);
  Future<void> setToolsCategory(String value) => _write(_kCategory, value);
  Future<void> setLastEmail(String value) => _write(_kEmail, value);

  Future<void> clearLastEmail() async {
    final p = _prefs;
    if (p == null) {
      _fallback.remove(_kEmail);
    } else {
      await p.remove(_kEmail);
    }
  }

  T? _read<T>(String key) {
    final p = _prefs;
    final Object? v = p == null ? _fallback[key] : p.get(key);
    return v is T ? v : null;
  }

  Future<void> _write(String key, Object value) async {
    final p = _prefs;
    if (p == null) {
      _fallback[key] = value;
      return;
    }
    if (value is bool) {
      await p.setBool(key, value);
    } else if (value is String) {
      await p.setString(key, value);
    }
  }
}
