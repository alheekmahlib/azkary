import 'package:get/get.dart';

import '../../data/storage/settings_repository.dart';

/// إعدادات تتأثر بها شاشات مفتوحة / Settings that open screens react to
class SettingsController extends GetxController {
  SettingsController(this._settings);

  static SettingsController get instance => Get.find<SettingsController>();

  final SettingsRepository _settings;

  late final RxBool haptics = _settings.haptics.obs;
  late final RxBool showStats = _settings.showStats.obs;

  void setHaptics(bool value) {
    haptics.value = value;
    _settings.setHaptics(value);
  }

  void setShowStats(bool value) {
    showStats.value = value;
    _settings.setShowStats(value);
  }
}
