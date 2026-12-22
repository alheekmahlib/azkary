import 'dart:async';
import 'dart:developer';

import 'package:adhan/adhan.dart';
import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

import '../../core/time/day_clock.dart';
import '../../data/geo/city_repository.dart';
import '../../data/models/place.dart';
import '../../data/storage/prayer_repository.dart';
import '../../data/storage/settings_repository.dart';
import '../today/occasions.dart';
import 'device_location.dart';
import 'prayer_day.dart';

/// المدينة ومواقيتها، وكل حسابها على الجهاز
/// The city and its prayer times, all calculated on the device
class PrayerController extends GetxController with WidgetsBindingObserver {
  PrayerController({
    required PrayerRepository repository,
    required SettingsRepository settings,
    this.location = const PlatformLocation(),
    DateTime Function()? now,
    CityRepository? cities,
  })  : _repository = repository,
        _settings = settings,
        _now = now ?? DateTime.now,
        _cities = cities;

  static PrayerController get instance => Get.find<PrayerController>();

  /// طهران و«أخرى» ليستا للاختيار / Not offered as choices
  static final List<CalculationMethod> methods = [
    for (final method in CalculationMethod.values)
      if (method != CalculationMethod.tehran &&
          method != CalculationMethod.other)
        method,
  ];

  final PrayerRepository _repository;
  final SettingsRepository _settings;
  final DeviceLocation location;
  final DateTime Function() _now;

  late final Rxn<Place> place = Rxn(_repository.place);
  late final Rxn<CalculationMethod> _method = Rxn(_repository.method);
  late final Rxn<Madhab> _madhab = Rxn(_repository.madhab);

  /// يزيد مع كل ما يغير المواقيت / Grows with whatever changes the times
  final RxInt changes = 0.obs;

  final Map<DateTime, PrayerDay?> _days = {};
  CityRepository? _cities;

  CalculationMethod get method =>
      _method.value ??
      place.value?.method ??
      CalculationMethod.muslim_world_league;

  Madhab get madhab => _madhab.value ?? place.value?.madhab ?? Madhab.shafi;

  /// يُقرأ الملف عند أول حاجة إليه / The file is read when first needed
  Future<CityRepository> cities() async =>
      _cities ??= await CityRepository.load();

  @override
  void onInit() {
    super.onInit();
    WidgetsBinding.instance.addObserver(this);
    DayClock.useBounds(_boundsOf);
    unawaited(_refreshAfterTravel());
  }

  @override
  void onClose() {
    WidgetsBinding.instance.removeObserver(this);
    DayClock.useBounds(null);
    super.onClose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(_refreshAfterTravel());
  }

  DayBounds? _boundsOf(DateTime day) => on(day)?.boundsFor(day);

  /// null بلا مدينة أو حيث لا تُحسب المواقيت / Null without a city or times
  PrayerDay? on(DateTime day) {
    changes.value; // يربط القارئ بالتغيير / Subscribes the reader
    final where = place.value;
    if (where == null) return null;
    final date = DateTime(day.year, day.month, day.day);
    if (_days.length > 60) _days.clear();
    return _days.putIfAbsent(
      date,
      () => PrayerDay.calculate(
        date,
        place: where,
        method: method,
        madhab: madhab,
        isRamadan: hijriOf(date, _settings.hijriAdjustment).hMonth == 9,
      ),
    );
  }

  PrayerDay? get today => on(_now());

  Future<void> setPlace(Place value) async {
    place.value = value;
    await _repository.setPlace(value, utcOffset: _utcOffset);
    recalculate();
  }

  /// اختيار المتبع في البلد يعود تلقائياً عند تغيير المدينة
  /// Choosing the country's own method keeps following the city
  Future<void> setMethod(CalculationMethod value) async {
    _method.value = value == place.value?.method ? null : value;
    await _repository.setMethod(_method.value);
    recalculate();
  }

  Future<void> setMadhab(Madhab value) async {
    _madhab.value = value == place.value?.madhab ? null : value;
    await _repository.setMadhab(_madhab.value);
    recalculate();
  }

  /// يرمي [LocationException] إن تعذر / Throws [LocationException] on failure
  Future<Place> useDeviceLocation() async {
    final (latitude, longitude) = await location.locate();
    final found = (await cities()).nearest(latitude, longitude);
    await setPlace(found);
    return found;
  }

  void recalculate() {
    _days.clear();
    changes.value++;
    DayClock.changes.value++;
  }

  int get _utcOffset => _now().timeZoneOffset.inMinutes;

  /// تغيّر التوقيت يعني السفر غالباً. يُحدّث الموقع إن كان من الجهاز وإذنه قائم
  /// A new time zone suggests travel: update a device place if still allowed
  Future<void> _refreshAfterTravel() async {
    final where = place.value;
    if (where == null || _repository.utcOffset == _utcOffset) return;
    // المواقيت المحسوبة بالتوقيت القديم / Times cached in the old time zone
    recalculate();
    if (!where.isDevice) {
      await _repository.setPlace(where, utcOffset: _utcOffset);
      return;
    }
    try {
      if (await location.isGranted()) await useDeviceLocation();
    } catch (e) {
      log('Location refresh failed: $e', name: 'PrayerController');
    }
  }
}
