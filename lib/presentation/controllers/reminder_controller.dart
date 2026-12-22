import 'dart:async';
import 'dart:developer';

import 'package:day_night_time_picker/lib/daynight_timepicker.dart';
import 'package:day_night_time_picker/lib/state/time.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'reminder_model.dart';
import '../../core/services/notification_ids.dart';
import '../../core/services/notifications_helper.dart';

/// ReminderController - تحكم في التذكيرات والإشعارات المجدولة
/// Controller for managing reminders and scheduled notifications
///
/// منطق التذكيرات المستخرج من AzkaryController لفصل المسؤوليات.
/// Reminders logic extracted from AzkaryController for separation of concerns.
class ReminderController extends GetxController {
  ReminderController({ReminderNotifications? notifications})
      : _notifications = notifications ?? NotifyHelper();

  final ReminderNotifications _notifications;

  static ReminderController get instance =>
      Get.isRegistered<ReminderController>()
          ? Get.find<ReminderController>()
          : Get.put(ReminderController());

  // المتغيرات التفاعلية للتذكيرات / Reactive reminder variables
  final RxBool isReminderEnabled = false.obs;
  final Rx<Time> time = Time(hour: 11, minute: 30, second: 20).obs;
  final RxBool iosStyle = true.obs;
  final RxList<Reminder> reminders = <Reminder>[].obs;

  @override
  void onInit() {
    super.onInit();
    unawaited(loadReminders().then((_) => syncSchedules()));
    log('ReminderController initialized', name: 'ReminderController');
  }

  /// تحميل التذكيرات / Load reminders
  Future<void> loadReminders() async {
    try {
      List<Reminder> loadedReminders = await ReminderStorage.loadReminders();
      reminders.value = loadedReminders;
      log('Reminders loaded: ${reminders.length}', name: 'ReminderController');
    } catch (e) {
      log('Error loading reminders: $e', name: 'ReminderController');
    }
  }

  /// مطابقة الجداول مع التذكيرات المحفوظة عند كل تشغيل
  /// Match schedules to the stored reminders on every launch
  ///
  /// تُلغى جداول الإصدارات القديمة مرة واحدة لأن أرقامها ومواعيدها غير صالحة.
  /// Schedules from old releases are cancelled once: their ids and dates are wrong.
  Future<void> syncSchedules() async {
    try {
      if (!ReminderStorage.legacySchedulesCleared) {
        await _notifications.cancelAllSchedules();
        await ReminderStorage.markLegacySchedulesCleared();
      }
      if (!await _notifications.isAllowed()) return;
      for (final reminder in reminders.where((r) => r.isEnabled).toList()) {
        await _schedule(reminder);
      }
    } catch (e) {
      log('Error syncing schedules: $e', name: 'ReminderController');
    }
  }

  /// عرض منتقي الوقت، ويعيد null عند الإلغاء / Show time picker; null when cancelled
  Future<TimeOfDay?> pickTime(BuildContext context, Reminder reminder) async {
    TimeOfDay? picked;
    final color = Theme.of(context).colorScheme.surface;
    final style = TextStyle(fontFamily: 'kufi', fontSize: 14, color: color);
    await Navigator.of(context).push(
      showPicker(
        context: context,
        value: reminder.time,
        onChange: (selectedTime) => picked = selectedTime,
        accentColor: color,
        okText: 'ok'.tr,
        okStyle: style,
        cancelText: 'cancel'.tr,
        cancelStyle: style,
        themeData: ThemeData(cardColor: color),
      ),
    );
    return picked;
  }

  /// إضافة تذكير جديد / Add new reminder
  Future<void> addReminder() async {
    try {
      String reminderName = '';
      DateTime now = DateTime.now();
      Time currentTime = Time(hour: now.hour, minute: now.minute);

      reminders.add(Reminder(
          id: reminders.fold(-1, (max, r) => r.id > max ? r.id : max) + 1,
          isEnabled: false,
          time: currentTime,
          name: reminderName));

      await ReminderStorage.saveReminders(reminders);
      log('Reminder added, total: ${reminders.length}',
          name: 'ReminderController');
    } catch (e) {
      log('Error adding reminder: $e', name: 'ReminderController');
    }
  }

  /// حذف تذكير وإلغاء إشعاره، ورقم كل تذكير آخر يبقى ثابتاً
  /// Delete a reminder and its schedule; every other reminder keeps its id
  Future<void> deleteReminder(int index) async {
    if (index < 0 || index >= reminders.length) return;
    final reminder = reminders.removeAt(index);
    await ReminderStorage.saveReminders(reminders);
    await _cancel(reminder);
  }

  /// تغيير الوقت / Change time
  void onTimeChanged(Time newTime) {
    time.value = newTime;
    log('Time changed to: ${newTime.hour}:${newTime.minute}',
        name: 'ReminderController');
  }

  /// تحديث اسم تذكير، ونص إشعاره إن كان مفعّلاً
  /// Rename a reminder, and its notification text when enabled
  Future<void> updateReminderName(int index, String name) async {
    if (index < 0 || index >= reminders.length) return;
    final reminder = reminders[index]..name = name;
    await _save();
    if (reminder.isEnabled) await _schedule(reminder);
  }

  /// طلب إذن الإشعارات عند تفعيل تذكير فقط / Ask only when enabling a reminder
  Future<bool> requestPermission() async {
    try {
      return await _notifications.requestPermission();
    } catch (e) {
      log('Error requesting permission: $e', name: 'ReminderController');
      return false;
    }
  }

  /// تفعيل تذكير يومياً في وقت محدد / Enable a reminder daily at a given time
  Future<void> enableReminder(Reminder reminder, TimeOfDay at) async {
    reminder
      ..time = Time(hour: at.hour, minute: at.minute)
      ..isEnabled = true;
    await _save();
    await _schedule(reminder);
  }

  /// إيقاف تذكير وإلغاء إشعاره / Disable a reminder and cancel its schedule
  Future<void> disableReminder(Reminder reminder) async {
    reminder.isEnabled = false;
    await _save();
    await _cancel(reminder);
  }

  Future<void> _save() async {
    await ReminderStorage.saveReminders(reminders);
    reminders.refresh();
    update(['main_screen']);
  }

  Future<void> _schedule(Reminder reminder) async {
    try {
      await _notifications.scheduleDaily(
        notificationId: NotificationIds.reminder(reminder.id),
        name: reminder.name,
        hour: reminder.time.hour,
        minute: reminder.time.minute,
      );
    } catch (e) {
      log('Error scheduling reminder: $e', name: 'ReminderController');
    }
  }

  Future<void> _cancel(Reminder reminder) async {
    try {
      await _notifications
          .cancelNotification(NotificationIds.reminder(reminder.id));
    } catch (e) {
      log('Error cancelling reminder: $e', name: 'ReminderController');
    }
  }
}
