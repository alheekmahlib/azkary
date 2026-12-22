import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:hijri_date/hijri_date.dart';

import '../../core/time/day_clock.dart';
import '../../data/storage/settings_repository.dart';
import '../prayers/prayer_controller.dart';
import 'occasions.dart';

/// تاريخ اليوم الهجري ومناسباته، بتعديل يدوي لاختلاف الرؤية
/// Today's Hijri date and occasions, adjustable to local moon sighting
class HijriController extends GetxController with WidgetsBindingObserver {
  HijriController(this._settings, {DateTime Function()? now})
      : _now = now ?? DateTime.now;

  static HijriController get instance => Get.find<HijriController>();

  final SettingsRepository _settings;
  final DateTime Function() _now;

  late final RxInt adjustment = _settings.hijriAdjustment.obs;

  /// اليوم الميلادي / The calendar day
  late final Rx<DateTime> day = _today().obs;

  /// بعد المغرب تدخل ليلة اليوم التالي / After Maghrib the next day has begun
  late final RxBool isEve = DayClock.isAfterMaghrib(_now()).obs;
  late final Worker _clock;

  /// اليوم الذي يوافقه التاريخ الهجري / The day the Hijri date belongs to
  DateTime get hijriDay => isEve.value
      ? DateTime(day.value.year, day.value.month, day.value.day + 1)
      : day.value;

  HijriDate get date => hijriOf(hijriDay, adjustment.value);

  List<Occasion> get occasions =>
      Occasion.on(hijriDay, adjustment: adjustment.value);

  @override
  void onInit() {
    super.onInit();
    _clock = ever(DayClock.changes, (_) => refreshDay());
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
    if (state == AppLifecycleState.resumed) refreshDay();
  }

  void refreshDay() {
    day.value = _today();
    isEve.value = DayClock.isAfterMaghrib(_now());
  }

  void setAdjustment(int days) {
    adjustment.value = days;
    _settings.setHijriAdjustment(days);
    // عشاء رمضان في تقويم أم القرى متأخر / Ramadan moves Umm al-Qura's Isha
    PrayerController.instance.recalculate();
  }

  DateTime _today() {
    final now = _now();
    return DateTime(now.year, now.month, now.day);
  }
}
