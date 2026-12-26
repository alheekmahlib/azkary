import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:hijri_date/hijri_date.dart';

import '../../data/storage/settings_repository.dart';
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

  HijriDate get date => hijriOf(day.value, adjustment.value);

  List<Occasion> get occasions =>
      Occasion.on(day.value, adjustment: adjustment.value);

  @override
  void onInit() {
    super.onInit();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void onClose() {
    WidgetsBinding.instance.removeObserver(this);
    super.onClose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) refreshDay();
  }

  void refreshDay() => day.value = _today();

  void setAdjustment(int days) {
    adjustment.value = days;
    _settings.setHijriAdjustment(days);
  }

  DateTime _today() {
    final now = _now();
    return DateTime(now.year, now.month, now.day);
  }
}
