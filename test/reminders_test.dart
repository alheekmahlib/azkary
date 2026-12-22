import 'dart:io';

import 'package:adhan/adhan.dart';
import 'package:azkary/core/services/notification_ids.dart';
import 'package:azkary/core/services/notifications_helper.dart';
import 'package:azkary/data/models/place.dart';
import 'package:azkary/data/models/wird.dart';
import 'package:azkary/data/storage/prayer_repository.dart';
import 'package:azkary/data/storage/settings_repository.dart';
import 'package:azkary/features/prayers/prayer_controller.dart';
import 'package:azkary/features/reminders/reminder_plan.dart';
import 'package:azkary/presentation/controllers/reminder_controller.dart';
import 'package:azkary/presentation/controllers/reminder_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_storage/get_storage.dart';

import 'fake_notifications.dart';

Reminder _reminder(int id, {bool enabled = false, String name = ''}) =>
    Reminder(
      id: id,
      time: const TimeOfDay(hour: 5, minute: 30),
      isEnabled: enabled,
      name: name,
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory dir;
  late FakeNotifications fake;
  late ReminderController ctrl;
  late PrayerController prayers;
  final now = DateTime(2026, 12, 21, 9);

  setUpAll(() async {
    dir = await Directory.systemTemp.createTemp('azkary_test');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (_) async => dir.path,
    );
    await GetStorage.init();
  });

  setUp(() async {
    await GetStorage().erase();
    fake = FakeNotifications();
    prayers = PrayerController(
      repository: PrayerRepository(),
      settings: SettingsRepository(),
      location: FakeLocation(),
      now: () => now,
    );
    ctrl = ReminderController(
        prayers: prayers, notifications: fake, now: () => now);
  });

  test('daily schedule repeats and does not pin a date', () {
    final schedule = NotifyHelper.dailySchedule(5, 30);
    expect(schedule.repeats, isTrue);
    expect((schedule.hour, schedule.minute, schedule.second), (5, 30, 0));
    expect((schedule.year, schedule.month, schedule.day), (null, null, null));
  });

  test('ids of the kinds never collide and fit a 32-bit int', () {
    final ids = [
      NotificationIds.reminder(1),
      NotificationIds.post(1),
      NotificationIds.feedbackReply('1'),
      NotificationIds.prayer(1),
      NotificationIds.renewal,
    ];
    expect(ids.toSet(), hasLength(5));
    for (var i = 0; i < 2000; i++) {
      final reply = NotificationIds.feedbackReply('reply-$i');
      expect(reply, inInclusiveRange(3000000, 3999999));
    }
    expect(NotificationIds.reminder(999999), lessThan(NotificationIds.post(0)));
  });

  Future<Reminder> added(int hour, {String name = ''}) =>
      ctrl.addReminder(name: name, time: TimeOfDay(hour: hour, minute: 15));

  test('enabling schedules, disabling cancels, both are saved', () async {
    final reminder = await added(6);
    expect(fake.scheduled, isEmpty);

    expect(await ctrl.enable(reminder), isTrue);
    expect(fake.scheduled, {NotificationIds.reminder(0): '@6:15'});
    expect((await ReminderStorage.loadReminders()).single.isEnabled, isTrue);

    await ctrl.disable(reminder);
    expect(fake.scheduled, isEmpty);
    expect((await ReminderStorage.loadReminders()).single.isEnabled, isFalse);
  });

  test('deleting one reminder leaves the others scheduled', () async {
    for (var i = 0; i < 3; i++) {
      await ctrl.enable(await added(i));
    }
    await ctrl.delete(ctrl.reminders.first);
    expect(fake.scheduled, {
      NotificationIds.reminder(1): '@1:15',
      NotificationIds.reminder(2): '@2:15',
    });

    await added(9);
    expect(ctrl.reminders.map((r) => r.id), [1, 2, 3]);
  });

  test('editing updates the notification only when enabled', () async {
    final reminder = await added(1);
    await ctrl.edit(reminder, name: 'a');
    expect(fake.scheduled, isEmpty);
    await ctrl.enable(reminder);
    await ctrl.edit(reminder,
        name: 'b', time: const TimeOfDay(hour: 7, minute: 0));
    expect(fake.scheduled.values, ['b@7:0']);
  });

  test('a wird has one reminder at its suggested time', () async {
    final first = await ctrl.ensureForWird(Wird.evening);
    expect(await ctrl.ensureForWird(Wird.evening), same(first));
    expect(first.time, const TimeOfDay(hour: 16, minute: 30));
    expect(ctrl.free, isEmpty);
    expect(
        (await ReminderStorage.loadReminders()).single.wirdId, Wird.evening.id);
  });

  test('a refused permission enables nothing', () async {
    fake.allowed = false;
    final reminder = await added(6);
    expect(await ctrl.enable(reminder), isFalse);
    expect(reminder.isEnabled, isFalse);
    expect(ctrl.isAllowed.value, isFalse);
    expect(fake.scheduled, isEmpty);
  });

  test('upgrade drops old schedules and keeps every reminder', () async {
    await ReminderStorage.saveReminders([
      _reminder(0, enabled: true, name: 'on'),
      _reminder(1, name: 'off'),
    ]);
    fake.scheduled.addAll({0: 'old', 1: 'old', 57: 'old post'});

    await ctrl.loadReminders();
    await ctrl.syncSchedules();
    expect(ctrl.reminders, hasLength(2));
    expect(fake.scheduled, {NotificationIds.reminder(0): 'on@5:30'});

    fake.scheduled[NotificationIds.post(9)] = 'post';
    await ctrl.syncSchedules();
    expect(fake.scheduled, contains(NotificationIds.post(9)));
  });

  test('nothing is scheduled without permission', () async {
    await ReminderStorage.saveReminders([_reminder(0, enabled: true)]);
    fake.allowed = false;
    await ctrl.loadReminders();
    await ctrl.syncSchedules();
    expect(fake.scheduled, isEmpty);
    expect(ctrl.reminders.single.isEnabled, isTrue);
  });

  group('with prayers', () {
    // نقطة على خط الجهاز الزمني، فتوافق الاختبارات أي جهاز
    // On the test machine's own meridian, so any time zone works
    final city = Place(
      name: 'Test',
      arabicName: 'اختبار',
      latitude: 21.4,
      longitude: now.timeZoneOffset.inMinutes / 4,
      method: CalculationMethod.umm_al_qura,
      madhab: Madhab.shafi,
    );

    Future<void> settle() => pumpEventQueue(times: 200);

    Future<void> enableAll() async {
      for (final wird in Wird.daily) {
        await ctrl.enable(await ctrl.ensureForWird(wird));
      }
    }

    test('without a city everything keeps its set time', () async {
      await ctrl.enable(await ctrl.ensureForWird(Wird.morning));
      expect(fake.once, isEmpty);
      expect(fake.scheduled.values.single, endsWith('@6:0'));
    });

    test('five days are scheduled, then one renewal', () async {
      await prayers.setPlace(city);
      await enableAll();
      final renewal = fake.once.remove(NotificationIds.renewal)!;
      final times = fake.once.values.toList();
      expect(times, hasLength(40));
      expect(times.every((t) => t.isAfter(now)), isTrue);
      expect(renewal.isAfter(times.last), isTrue);
      expect(renewal.difference(now).inDays, 5);

      final fajr = prayers.on(DateTime(2026, 12, 22))!.fajr;
      expect(times, contains(fajr.add(const Duration(minutes: 20))));
    });

    test('never more than iOS keeps, whatever is enabled', () async {
      await prayers.setPlace(city);
      for (var i = 0; i < ReminderController.maxFree; i++) {
        await ctrl.enable(await added(i));
      }
      await enableAll();
      for (var i = 0; i < 4; i++) {
        final wird = Wird(
            id: 'wird-$i',
            name: 'w',
            time: WirdTime.values[i],
            items: const []);
        await ctrl.enable(await ctrl.ensureForWird(wird));
      }
      expect(fake.scheduled.length, ReminderPlan.maxPending);
      expect(ctrl.canAddFree, isFalse);
      final renewal = fake.once.remove(NotificationIds.renewal)!;
      expect(fake.once.values.every((t) => !t.isAfter(renewal)), isTrue);
    });

    test('unchanged plans are not scheduled again', () async {
      await prayers.setPlace(city);
      await enableAll();
      final calls = fake.onceCalls;
      await ctrl.syncSchedules();
      expect(fake.onceCalls, calls);
    });

    test('choosing a city replaces the daily notification', () async {
      ctrl.onInit();
      await settle();
      await ctrl.enable(await ctrl.ensureForWird(Wird.evening));
      expect(fake.scheduled, contains(NotificationIds.reminder(0)));
      await prayers.setPlace(city);
      await settle();
      expect(fake.scheduled, isNot(contains(NotificationIds.reminder(0))));
      expect(fake.once, hasLength(6));

      final before = fake.once[NotificationIds.prayer(0)]!;
      await prayers.setMadhab(Madhab.hanafi);
      await settle();
      expect(fake.once[NotificationIds.prayer(0)]!.isAfter(before), isTrue);
      ctrl.onClose();
    });

    test('a set time leaves the prayer, disabling cancels all', () async {
      await prayers.setPlace(city);
      final reminder = await ctrl.ensureForWird(Wird.sleep);
      await ctrl.enable(reminder);
      expect(fake.once, hasLength(6));

      await ctrl.edit(reminder,
          isFixed: true, time: const TimeOfDay(hour: 22, minute: 0));
      expect(fake.once, isEmpty);
      expect(fake.scheduled.values.single, endsWith('@22:0'));

      await ctrl.edit(reminder, isFixed: false, offset: 30);
      expect(fake.once, hasLength(6));
      expect(fake.scheduled, isNot(contains(NotificationIds.reminder(0))));
      final saved = (await ReminderStorage.loadReminders()).single;
      expect((saved.offset, saved.isFixed, saved.prayers.single),
          (30, false, WirdTime.isha));

      await ctrl.disable(reminder);
      expect(fake.scheduled, isEmpty);
    });

    test('where the sun never rises the set time stands in', () async {
      await prayers.setPlace(const Place(
        name: 'Tromsø',
        arabicName: '',
        latitude: 69.65,
        longitude: 18.96,
        method: CalculationMethod.muslim_world_league,
        madhab: Madhab.shafi,
      ));
      expect(prayers.today, isNull);
      await ctrl.enable(await ctrl.ensureForWird(Wird.morning));
      expect(fake.once[NotificationIds.prayer(0)], DateTime(2026, 12, 22, 6));
      await ctrl.enable(await ctrl.ensureForWird(Wird.afterPrayer));
      expect(fake.once, hasLength(6));
    });
  });
}
