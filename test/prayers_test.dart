import 'dart:io';

import 'package:adhan/adhan.dart';
import 'package:azkary/core/time/day_clock.dart';
import 'package:azkary/data/geo/city_repository.dart';
import 'package:azkary/data/models/place.dart';
import 'package:azkary/data/storage/prayer_repository.dart';
import 'package:azkary/data/storage/settings_repository.dart';
import 'package:azkary/features/prayers/device_location.dart';
import 'package:azkary/features/prayers/prayer_controller.dart';
import 'package:azkary/features/prayers/prayer_day.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_storage/get_storage.dart';

import 'fake_notifications.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late CityRepository cities;

  setUpAll(() async {
    final dir = await Directory.systemTemp.createTemp('azkary_test');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (_) async => dir.path,
    );
    await GetStorage.init();
    cities = await CityRepository.load();
  });

  City first(String query) => cities.search(query).first;

  group('cities', () {
    test('found in Arabic with or without marks, and in English', () {
      for (final (query, name) in [
        ('مكة', 'Makkah'),
        ('مكه', 'Makkah'),
        ('mecca', 'Makkah'),
        ('المدينة المنورة', 'Madinah'),
        ('القدس', 'Jerusalem'),
        ('الرياض', 'Riyadh'),
        ('رياض', 'Riyadh'),
        ('صنعاء', 'Sanaa'),
        ('القاهره', 'Cairo'),
        ('london', 'London'),
        ('sao paulo', 'São Paulo'),
      ]) {
        expect(first(query).name, name, reason: query);
      }
      expect(cities.search('م'), isEmpty);
      expect(cities.search('zzzzz'), isEmpty);
      expect(cities.search('ال').length, CityRepository.maxResults);
    });

    test('each brings its country’s method', () {
      expect(first('مكة').toPlace().method, CalculationMethod.umm_al_qura);
      expect(first('القاهرة').toPlace().method, CalculationMethod.egyptian);
      expect(first('istanbul').toPlace().madhab, Madhab.hanafi);
    });

    test('the device position is rounded and named by the nearest city', () {
      final near = cities.nearest(21.41234, 39.81234);
      expect((near.name, near.latitude, near.longitude, near.isDevice),
          ('Makkah', 21.41, 39.81, true));
      // وسط المحيط لا اسم له / Mid-ocean has no name
      expect(cities.nearest(-40, -120).name, isEmpty);
    });
  });

  group('times', () {
    PrayerDay? at(String city, DateTime day, {bool isRamadan = false}) {
      final place = first(city).toPlace();
      return PrayerDay.calculate(day,
          place: place,
          method: place.method,
          madhab: place.madhab,
          isRamadan: isRamadan);
    }

    test('Ramadan delays Isha by half an hour in Umm al-Qura only', () {
      final day = DateTime(2026, 12, 21);
      Duration shift(String city) =>
          at(city, day, isRamadan: true)!.isha.difference(at(city, day)!.isha);
      expect(shift('مكة'), const Duration(minutes: 30));
      expect(shift('القاهرة'), Duration.zero);
      final makkah = at('مكة', day)!;
      expect(makkah.isha.difference(makkah.maghrib).inMinutes, 90);
    });

    test('ordered all year in cities up to high latitudes', () {
      for (final city in ['مكة', 'jakarta', 'london', 'oslo', 'cape town']) {
        for (var i = 0; i < 365; i += 5) {
          final day = DateTime(2027, 1, 1 + i);
          expect(at(city, day), isNotNull, reason: '$city $day');
        }
      }
    });
  });

  group('controller', () {
    late FakeLocation location;
    late DateTime now;

    PrayerController create() => PrayerController(
          repository: PrayerRepository(),
          settings: SettingsRepository(),
          location: location,
          cities: cities,
          now: () => now,
        );

    setUp(() async {
      await GetStorage().erase();
      location = FakeLocation();
      now = DateTime(2026, 12, 21, 12);
    });

    tearDown(() => DayClock.useBounds(null));

    test('settings follow the city until the user chooses', () async {
      final prayers = create();
      await prayers.setPlace(first('مكة').toPlace());
      expect(prayers.method, CalculationMethod.umm_al_qura);
      await prayers.setPlace(first('القاهرة').toPlace());
      expect(prayers.method, CalculationMethod.egyptian);

      await prayers.setMethod(CalculationMethod.karachi);
      await prayers.setPlace(first('مكة').toPlace());
      expect(create().method, CalculationMethod.karachi);
      // العودة إلى المتبع في البلد تتبع المدينة من جديد
      // Going back to the usual method follows the city again
      await prayers.setMethod(CalculationMethod.umm_al_qura);
      await prayers.setPlace(first('القاهرة').toPlace());
      expect(create().method, CalculationMethod.egyptian);
    });

    test('a failed location changes nothing', () async {
      location.failure = LocationFailure.denied;
      final prayers = create();
      await expectLater(
          prayers.useDeviceLocation(), throwsA(isA<LocationException>()));
      expect(prayers.place.value, isNull);
    });

    test('the day’s parts and dawn follow the prayers', () async {
      final prayers = create()..onInit();
      await prayers.setPlace(Place(
        name: 'Test',
        arabicName: '',
        latitude: 21.4,
        longitude: now.timeZoneOffset.inMinutes / 4,
        method: CalculationMethod.umm_al_qura,
        madhab: Madhab.shafi,
      ));
      final today = prayers.today!;
      const minute = Duration(minutes: 1);
      expect(DayClock.periodOf(today.fajr.subtract(minute)), DayPart.night);
      expect(DayClock.periodOf(today.fajr), DayPart.fajr);
      expect(DayClock.periodOf(today.sunrise), DayPart.day);
      expect(DayClock.periodOf(today.asr), DayPart.evening);
      expect(DayClock.periodOf(today.isha), DayPart.night);
      expect(
          DayClock.dayOf(today.fajr.subtract(minute)), DateTime(2026, 12, 20));
      expect(DayClock.dayOf(today.fajr), DateTime(2026, 12, 21));
      expect(DayClock.isAfterMaghrib(today.maghrib.subtract(minute)), isFalse);
      expect(DayClock.isAfterMaghrib(today.maghrib), isTrue);
    });

    test('a new time zone refreshes a device place only when allowed',
        () async {
      final makkah = cities.nearest(21.42, 39.83);
      Future<String> reopened({required bool granted}) async {
        await PrayerRepository().setPlace(makkah, utcOffset: 9999);
        location
          ..granted = granted
          ..position = (30.04, 31.24);
        final prayers = create()..onInit();
        await pumpEventQueue();
        final name = prayers.place.value!.name;
        prayers.onClose();
        return name;
      }

      expect(await reopened(granted: false), 'Makkah');
      expect(await reopened(granted: true), 'Cairo');
    });
  });
}
