import 'dart:async';
import 'dart:developer';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/services/notification_ids.dart';
import '../../core/services/notifications_helper.dart';
import '../../data/models/wird.dart';
import 'reminder_model.dart';

/// التذكيرات وجداولها / Reminders and their schedules
class ReminderController extends GetxController with WidgetsBindingObserver {
  ReminderController({ReminderNotifications? notifications})
      : _notifications = notifications ?? NotifyHelper();

  static ReminderController get instance => Get.find<ReminderController>();

  /// مواعيد مقترحة حتى تُحسب مواقيت الصلاة في المرحلة 5
  /// Suggested times until prayer times are calculated in phase 5
  static const Map<String, TimeOfDay> suggested = {
    'cat-001': TimeOfDay(hour: 6, minute: 0),
    'cat-002': TimeOfDay(hour: 16, minute: 30),
    'cat-029': TimeOfDay(hour: 21, minute: 30),
  };

  final ReminderNotifications _notifications;

  final RxList<Reminder> reminders = <Reminder>[].obs;

  /// يُفترض السماح حتى يُعرف خلافه / Assumed until known otherwise
  final RxBool isAllowed = true.obs;

  @override
  void onInit() {
    super.onInit();
    WidgetsBinding.instance.addObserver(this);
    unawaited(loadReminders().then((_) => syncSchedules()));
  }

  @override
  void onClose() {
    WidgetsBinding.instance.removeObserver(this);
    super.onClose();
  }

  /// قد يعود المستخدم من إعدادات الجهاز بعد السماح أو المنع
  /// The user may come back from the device settings
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(syncSchedules());
  }

  Future<void> loadReminders() async {
    try {
      reminders.value = await ReminderStorage.loadReminders();
    } catch (e) {
      log('Error loading reminders: $e', name: 'ReminderController');
    }
  }

  /// مطابقة الجداول مع التذكيرات المحفوظة / Match schedules to reminders
  ///
  /// تُلغى جداول الإصدارات القديمة مرة واحدة لأن أرقامها ومواعيدها غير صالحة.
  /// Schedules from old releases are cancelled once: ids and dates are wrong.
  Future<void> syncSchedules() async {
    try {
      if (!ReminderStorage.legacySchedulesCleared) {
        await _notifications.cancelAllSchedules();
        await ReminderStorage.markLegacySchedulesCleared();
      }
      isAllowed.value = await _notifications.isAllowed();
      if (!isAllowed.value) return;
      for (final reminder in reminders.where((r) => r.isEnabled).toList()) {
        await _schedule(reminder);
      }
    } catch (e) {
      log('Error syncing schedules: $e', name: 'ReminderController');
    }
  }

  int get enabledCount =>
      isAllowed.value ? reminders.where((r) => r.isEnabled).length : 0;

  /// تذكيرات لا تخص ورداً / Reminders not tied to a wird
  List<Reminder> get free => reminders.where((r) => r.wirdId == null).toList();

  Reminder? forWird(String wirdId) =>
      reminders.where((r) => r.wirdId == wirdId).firstOrNull;

  Future<Reminder> addReminder({
    String name = '',
    TimeOfDay? time,
    String? wirdId,
  }) async {
    final reminder = Reminder(
      // رقم كل تذكير ثابت، ومنه رقم إشعاره / Ids are stable, as schedules use them
      id: reminders.fold(-1, (max, r) => r.id > max ? r.id : max) + 1,
      time: time ?? TimeOfDay.now(),
      name: name,
      wirdId: wirdId,
    );
    reminders.add(reminder);
    await _save();
    return reminder;
  }

  /// تذكير الورد، ويُنشأ عند أول حاجة إليه / Created when first needed
  Future<Reminder> ensureForWird(Wird wird, {TimeOfDay? time}) async =>
      forWird(wird.id) ??
      await addReminder(
        name: wird.title,
        time: time ?? suggested[wird.id],
        wirdId: wird.id,
      );

  Future<void> delete(Reminder reminder) async {
    if (!reminders.remove(reminder)) return;
    await _save();
    await _cancel(reminder);
  }

  /// يعدّل الاسم أو الوقت، والإشعار معهما إن كان مفعّلاً
  /// Edits name or time, and the notification with them when enabled
  Future<void> edit(Reminder reminder, {String? name, TimeOfDay? time}) async {
    reminder
      ..name = name ?? reminder.name
      ..time = time ?? reminder.time;
    await _save();
    if (reminder.isEnabled) await _schedule(reminder);
  }

  /// طلب الإذن عند تفعيل تذكير فقط / Ask only when enabling a reminder
  Future<bool> requestPermission() async {
    try {
      isAllowed.value = await _notifications.requestPermission();
    } catch (e) {
      log('Error requesting permission: $e', name: 'ReminderController');
      isAllowed.value = false;
    }
    return isAllowed.value;
  }

  /// يعيد false إن مُنعت الإشعارات، ولا يغيّر شيئاً عندها
  /// False, changing nothing, when notifications are not allowed
  Future<bool> enable(Reminder reminder) async {
    if (!await requestPermission()) return false;
    reminder.isEnabled = true;
    await _save();
    await _schedule(reminder);
    return true;
  }

  Future<void> disable(Reminder reminder) async {
    reminder.isEnabled = false;
    await _save();
    await _cancel(reminder);
  }

  Future<void> openSystemSettings() => _notifications.openSystemSettings();

  Future<void> _save() async {
    await ReminderStorage.saveReminders(reminders);
    reminders.refresh();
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
