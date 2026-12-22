import 'package:get_storage/get_storage.dart';

/// اختيار المستخدم للألوان / The user's colour choice
enum AppearanceMode { auto, system, day, night }

/// إعدادات المظهر والقراءة / Appearance and reading settings
class SettingsRepository {
  SettingsRepository([GetStorage? box]) : _box = box ?? GetStorage();

  static const String legacyThemeKey = 'selected_theme';
  static const String _appearanceKey = 'appearance';
  static const String _listModeKey = 'reader_list_mode';
  static const String _hapticsKey = 'haptics';

  final GetStorage _box;

  /// قبل 2.0 كان الاختيار أخضر أو أزرق أو داكناً، فالداكن وحده يصير ليلياً
  /// Before 2.0 the choice was green, blue or dark; only dark becomes night
  AppearanceMode get appearance {
    final saved = _box.read<String>(_appearanceKey);
    if (saved != null) {
      return AppearanceMode.values.asNameMap()[saved] ?? AppearanceMode.auto;
    }
    return _box.read<String>(legacyThemeKey) == 'dark'
        ? AppearanceMode.night
        : AppearanceMode.auto;
  }

  Future<void> setAppearance(AppearanceMode mode) =>
      _box.write(_appearanceKey, mode.name);

  /// قائمة بدل ذكر في الصفحة / A list instead of one dhikr per page
  bool get readerListMode => _box.read<bool>(_listModeKey) ?? false;

  Future<void> setReaderListMode(bool value) => _box.write(_listModeKey, value);

  /// اهتزاز عند اكتمال التكرار / Vibrate when a repeat count completes
  bool get haptics => _box.read<bool>(_hapticsKey) ?? true;

  Future<void> setHaptics(bool value) => _box.write(_hapticsKey, value);
}
