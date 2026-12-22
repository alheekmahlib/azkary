import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

import '../../core/time/day_clock.dart';
import '../../data/storage/settings_repository.dart';

/// يختار ألوان الواجهة حسب الوقت أو اختيار المستخدم
/// Picks the UI colours from the time of day or the user's choice
class AppearanceController extends GetxController with WidgetsBindingObserver {
  AppearanceController(this._settings, {DateTime Function()? now})
      : _now = now ?? DateTime.now;

  static AppearanceController get instance => Get.find<AppearanceController>();

  final SettingsRepository _settings;
  final DateTime Function() _now;

  late final Rx<AppearanceMode> mode = _settings.appearance.obs;
  late final Rx<DayPart> period = _current().obs;
  bool _reading = false;
  late final Worker _clock;

  bool get isDark => period.value == DayPart.night;

  @override
  void onInit() {
    super.onInit();
    _clock = ever(DayClock.changes, (_) => refreshPeriod());
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void onClose() {
    _clock.dispose();
    WidgetsBinding.instance.removeObserver(this);
    super.onClose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) refreshPeriod();
  }

  @override
  void didChangePlatformBrightness() => refreshPeriod();

  void setMode(AppearanceMode value) {
    mode.value = value;
    _settings.setAppearance(value);
    period.value = _current();
  }

  /// لا يتغير اللون أثناء القراءة، بل عند الخروج منها
  /// Colours never change while reading, only on leaving
  void setReading(bool value) {
    _reading = value;
    // تُغلق الشاشة أثناء بناء الإطار، فيؤجل التغيير إلى ما بعده
    // The screen closes mid-frame, so the change waits for the next one
    if (!value) {
      WidgetsBinding.instance.addPostFrameCallback((_) => refreshPeriod());
    }
  }

  void refreshPeriod() {
    if (!_reading) period.value = _current();
  }

  DayPart _current() =>
      partAt(_now()) ??
      (WidgetsBinding.instance.platformDispatcher.platformBrightness ==
              Brightness.dark
          ? DayPart.night
          : DayPart.day);

  /// ألوان ساعة بعينها، أو null إن كانت تتبع النظام
  /// The colours of a given time, or null when they follow the system
  DayPart? partAt(DateTime time) => switch (mode.value) {
        AppearanceMode.auto => DayClock.periodOf(time),
        AppearanceMode.day => DayPart.day,
        AppearanceMode.night => DayPart.night,
        AppearanceMode.system => null,
      };
}
