import 'dart:async';
import 'dart:developer';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/services/notification_ids.dart';
import '../../core/services/notifications_helper.dart';
import '../../data/models/wird.dart';
import 'reminder_model.dart';

/// التذكيرات وجداولها: لكل تذكير إشعار يومي متكرر في وقته
/// Reminders and schedules: each is one daily notification at its time
class ReminderController extends GetxController with WidgetsBindingObserver {
  ReminderController({ReminderNotifications? notifications})
      : _notifications = notifications ?? NotifyHelper();

  static ReminderController get instance => Get.find<ReminderController>();

  /// مع حد iOS يبقى للأوراد مكان / Leaves room for the awrad on iOS
  static const int maxFree = 20;

  final ReminderNotifications _notifications;

  final RxList<Reminder> reminders = <Reminder>[].obs;

  /// يُفترض السماح حتى يُعرف خلافه / Assumed until known otherwise
  final RxBool isAllowed = true.obs;

  @override
  void onInit() {
    super.onInit();
    WidgetsBinding.instance.addObserver(this);
    final loaded = loadReminders();
    // بعد الإطار الأول، فنصوص الإشعارات بلغة الواجهة
    // After the first frame, so notification texts use the UI language
    WidgetsBinding.instance.addPostFrameCallback(
        (_) => unawaited(loaded.then((_) => syncSchedules())));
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
  /// تُلغى جداول الإصدارات القديمة مرة واحدة: أرقام 1.0.13 ومواعيدها غير صالحة،
  /// وإشعارات 2.0.0 كانت مع الصلاة.
  /// Schedules from old releases are cancelled once: 1.0.13 had wrong ids and
  /// dates, and 2.0.0 scheduled notifications with prayers.
  Future<void> syncSchedules() async {
    try {
      if (!ReminderStorage.oldSchedulesCleared) {
        await _notifications.cancelAllSchedules();
        await ReminderStorage.markOldSchedulesCleared();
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

  bool get canAddFree => free.length < maxFree;

  Reminder? forWird(String wirdId) =>
      reminders.where((r) => r.wirdId == wirdId).firstOrNull;

  Future<Reminder> addReminder({String name = '', TimeOfDay? time}) =>
      _add((id) => Reminder(id: id, name: name, time: time ?? TimeOfDay.now()));

  Future<Reminder> _add(Reminder Function(int id) create) async {
    // رقم كل تذكير ثابت، ومنه رقم إشعاره / Ids are stable, as schedules use them
    final reminder =
        create(reminders.fold(-1, (max, r) => r.id > max ? r.id : max) + 1);
    reminders.add(reminder);
    await _save();
    return reminder;
  }

  /// تذكير الورد كما سيُنشأ، دون حفظه / A wird's reminder before it is saved
  Reminder draftFor(Wird wird, {int id = -1, TimeOfDay? time}) => Reminder(
        id: id,
        name: wird.title,
        wirdId: wird.id,
        time: time ?? Reminder.suggested[wird.id] ?? TimeOfDay.now(),
      );

  /// تذكير الورد، ويُنشأ عند أول حاجة إليه / Created when first needed
  Future<Reminder> ensureForWird(Wird wird, {TimeOfDay? time}) async =>
      forWird(wird.id) ??
      await _add((id) => draftFor(wird, id: id, time: time));

  Future<void> delete(Reminder reminder) async {
    if (!reminders.remove(reminder)) return;
    await _save();
    await _cancel(reminder);
  }

  /// يعدّل التذكير، والإشعار معه إن كان مفعّلاً
  /// Edits a reminder, and its notification with it when enabled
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
        wirdId: reminder.wirdId,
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
