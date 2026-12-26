import 'dart:io';

import 'package:azkary/core/services/notification_ids.dart';
import 'package:azkary/core/services/notifications_helper.dart';
import 'package:azkary/data/migration/prayer_times_removal.dart';
import 'package:azkary/data/models/wird.dart';
import 'package:azkary/data/storage/wird_repository.dart';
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
    ctrl = ReminderController(notifications: fake);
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
    ];
    expect(ids.toSet(), hasLength(3));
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

  group('moving 2.0.0 prayer reminders to set times', () {
    Map<String, dynamic> linked(int id, String wird, List<String> prayers,
            {int hour = 12, int minute = 0, bool fixed = false}) =>
        {
          'id': id,
          'hour': hour,
          'minute': minute,
          'isEnabled': true,
          'name': wird,
          'wird': wird,
          'prayers': prayers,
          'offset': 20,
          'fixed': fixed,
        };

    Map<String, dynamic> wird(String id, String time) =>
        {'id': id, 'name': id, 'time': time, 'items': <dynamic>[]};

    test('keeps each reminder at a set time, and drops the city', () async {
      final box = GetStorage();
      await box.write('reminders', [
        linked(0, 'cat-001', ['fajr'], hour: 6),
        linked(1, 'cat-029', ['isha'], hour: 23, minute: 10, fixed: true),
        linked(2, 'cat-027', ['fajr', 'dhuhr', 'asr', 'maghrib', 'isha']),
        linked(3, 'wird-1', ['maghrib']),
        {'id': 4, 'hour': 8, 'minute': 5, 'isEnabled': true, 'name': 'free'},
      ]);
      await box.write('awrad', [
        wird('wird-1', 'maghrib'),
        wird('wird-2', 'dhuhr'),
        wird('wird-3', 'fixed'),
      ]);
      await box.write('prayer_place', {'name': 'Makkah'});
      // ما جدوله 2.0.0 مع الصلاة / What 2.0.0 had scheduled with prayers
      await box.write('reminders_legacy_schedules_cleared', true);
      fake.scheduled.addAll({4000000: 'fajr', 4999999: 'renewal'});

      await PrayerTimesRemoval().run();
      await ctrl.loadReminders();
      await ctrl.syncSchedules();

      expect(fake.scheduled, {
        NotificationIds.reminder(0): 'cat-001@6:0',
        NotificationIds.reminder(1): 'cat-029@23:10',
        NotificationIds.reminder(3): 'wird-1@19:0',
        NotificationIds.reminder(4): 'free@8:5',
      });
      expect(WirdRepository().read().map((w) => w.time),
          [WirdTime.fixed, WirdTime.none, WirdTime.fixed]);
      expect(box.hasData('prayer_place'), isFalse);
    });

    test('runs once, so later edits stay', () async {
      await PrayerTimesRemoval().run();
      final saved = [
        linked(0, 'wird-1', ['fajr'], hour: 22),
      ];
      await GetStorage().write('reminders', saved);
      await PrayerTimesRemoval().run();
      expect(GetStorage().read<List<dynamic>>('reminders'), saved);
    });
  });
}
