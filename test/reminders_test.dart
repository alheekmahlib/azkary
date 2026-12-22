import 'dart:io';

import 'package:azkary/core/services/notification_ids.dart';
import 'package:azkary/core/services/notifications_helper.dart';
import 'package:azkary/presentation/controllers/reminder_controller.dart';
import 'package:azkary/presentation/controllers/reminder_model.dart';
import 'package:day_night_time_picker/lib/state/time.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_storage/get_storage.dart';

class _FakeNotifications implements ReminderNotifications {
  bool allowed = true;

  /// رقم الإشعار ← وصفه / notification id -> description
  final Map<int, String> scheduled = {};

  @override
  Future<bool> isAllowed() async => allowed;

  @override
  Future<bool> requestPermission() async => allowed;

  @override
  Future<void> scheduleDaily({
    required int notificationId,
    required String name,
    required int hour,
    required int minute,
  }) async =>
      scheduled[notificationId] = '$name@$hour:$minute';

  @override
  Future<void> cancelNotification(int notificationId) async =>
      scheduled.remove(notificationId);

  @override
  Future<void> cancelAllSchedules() async => scheduled.clear();
}

Reminder _reminder(int id, {bool enabled = false, String name = ''}) =>
    Reminder(
      id: id,
      time: Time(hour: 5, minute: 30),
      isEnabled: enabled,
      name: name,
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory dir;
  late _FakeNotifications fake;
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
    fake = _FakeNotifications();
    ctrl = ReminderController(notifications: fake);
  });

  test('daily schedule repeats and does not pin a date', () {
    final schedule = NotifyHelper.dailySchedule(5, 30);
    expect(schedule.repeats, isTrue);
    expect((schedule.hour, schedule.minute, schedule.second), (5, 30, 0));
    expect((schedule.year, schedule.month, schedule.day), (null, null, null));
  });

  test('ids of the three kinds never collide and fit a 32-bit int', () {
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

  test('enabling schedules, disabling cancels, both are saved', () async {
    await ctrl.addReminder();
    final reminder = ctrl.reminders.single;
    expect(fake.scheduled, isEmpty);

    await ctrl.enableReminder(reminder, const TimeOfDay(hour: 6, minute: 15));
    expect(fake.scheduled, {NotificationIds.reminder(0): '@6:15'});
    expect((await ReminderStorage.loadReminders()).single.isEnabled, isTrue);

    await ctrl.disableReminder(reminder);
    expect(fake.scheduled, isEmpty);
    expect((await ReminderStorage.loadReminders()).single.isEnabled, isFalse);
  });

  test('deleting one reminder leaves the others scheduled', () async {
    for (var i = 0; i < 3; i++) {
      await ctrl.addReminder();
      await ctrl.enableReminder(
          ctrl.reminders[i], TimeOfDay(hour: i, minute: 0));
    }
    await ctrl.deleteReminder(0);
    expect(fake.scheduled, {
      NotificationIds.reminder(1): '@1:0',
      NotificationIds.reminder(2): '@2:0',
    });

    await ctrl.addReminder();
    expect(ctrl.reminders.map((r) => r.id), [1, 2, 3]);
  });

  test('renaming updates the notification only when enabled', () async {
    await ctrl.addReminder();
    await ctrl.updateReminderName(0, 'a');
    expect(fake.scheduled, isEmpty);
    await ctrl.enableReminder(
        ctrl.reminders[0], const TimeOfDay(hour: 1, minute: 2));
    await ctrl.updateReminderName(0, 'b');
    expect(fake.scheduled.values, ['b@1:2']);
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
}
