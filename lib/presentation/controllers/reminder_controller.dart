import 'dart:async';
import 'dart:developer';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/services/notification_ids.dart';
import '../../core/services/notifications_helper.dart';
import '../../data/models/wird.dart';
import '../../features/prayers/prayer_controller.dart';
import '../../features/reminders/reminder_plan.dart';
import 'reminder_model.dart';

/// التذكيرات وجداولها / Reminders and their schedules
///
/// ما له وقت ثابت إشعار يومي متكرر، وما يتبع الصلاة إشعارات لأيام قادمة.
/// A set time is one repeating notification; a prayer needs one per day.
class ReminderController extends GetxController with WidgetsBindingObserver {
  ReminderController({
    required PrayerController prayers,
    ReminderNotifications? notifications,
    DateTime Function()? now,
  })  : _prayers = prayers,
        _notifications = notifications ?? NotifyHelper(),
        _now = now ?? DateTime.now;

  static ReminderController get instance => Get.find<ReminderController>();

  /// مع حد iOS يبقى للأوراد مكان / Leaves room for the awrad on iOS
  static const int maxFree = 20;

  final PrayerController _prayers;
  final ReminderNotifications _notifications;
  final DateTime Function() _now;
  late final Worker _prayerChanges;

  final RxList<Reminder> reminders = <Reminder>[].obs;

  /// يُفترض السماح حتى يُعرف خلافه / Assumed until known otherwise
  final RxBool isAllowed = true.obs;

  /// آخر ما جُدول مع الصلاة، فلا يُعاد دون تغيير
  /// What was last scheduled with prayers, not repeated when unchanged
  String? _lastPlan;
  Future<void> _planning = Future.value();

  @override
  void onInit() {
    super.onInit();
    WidgetsBinding.instance.addObserver(this);
    _prayerChanges = ever(_prayers.changes, (_) => unawaited(_syncPrayers()));
    final loaded = loadReminders();
    // بعد الإطار الأول، فنصوص الإشعارات بلغة الواجهة
    // After the first frame, so notification texts use the UI language
    WidgetsBinding.instance.addPostFrameCallback(
        (_) => unawaited(loaded.then((_) => syncSchedules())));
  }

  @override
  void onClose() {
    WidgetsBinding.instance.removeObserver(this);
    _prayerChanges.dispose();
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
      if (!isAllowed.value) {
        _lastPlan = null;
        return;
      }
      for (final reminder in reminders.where((r) => r.isEnabled).toList()) {
        if (!followsPrayer(reminder)) await _scheduleDaily(reminder);
      }
      await _syncPrayers();
    } catch (e) {
      log('Error syncing schedules: $e', name: 'ReminderController');
    }
  }

  /// ما وصل من جديد أثناء الجدولة ينتظر دوره، فلا تتداخل دفعتان
  /// Requests queue up, so two batches never interleave
  Future<void> _syncPrayers() =>
      _planning = _planning.then((_) => _schedulePlan()).catchError((Object e) {
        _lastPlan = null;
        log('Error scheduling prayers: $e', name: 'ReminderController');
      });

  Future<void> _schedulePlan() async {
    if (!isAllowed.value) return;
    final enabled = reminders.where((r) => r.isEnabled).toList();
    final linked = enabled.where(followsPrayer).toList();
    // التذكير الذي صار يتبع الصلاة لا يبقى له إشعار ثابت
    // A reminder that now follows prayers keeps no daily notification
    for (final reminder in linked) {
      await _notifications
          .cancelNotification(NotificationIds.reminder(reminder.id));
    }
    final plan = ReminderPlan.build(
      now: _now(),
      reminders: linked,
      prayerTime: (day, prayer) => _prayers.on(day)?.of(prayer),
      capacity: ReminderPlan.maxPending - 1 - (enabled.length - linked.length),
    );
    final signature = [
      for (final s in plan.slots) '${s.at}|${s.reminder.id}|${s.reminder.name}',
      plan.renewAt,
    ].join('\n');
    if (signature == _lastPlan) return;

    final before = ReminderStorage.prayerSlots;
    final count = plan.slots.length;
    // يُحفظ الأكبر أولاً، فإن انقطعت الجدولة أُلغي كل ما بقي في المرة التالية
    // Save the larger count first so an interrupted batch is still cleaned up
    if (count > before) await ReminderStorage.setPrayerSlots(count);
    for (final (i, slot) in plan.slots.indexed) {
      await _notifications.scheduleOnce(
        notificationId: NotificationIds.prayer(i),
        name: slot.reminder.name,
        at: slot.at,
        wirdId: slot.reminder.wirdId,
      );
    }
    for (var i = count; i < before; i++) {
      await _notifications.cancelNotification(NotificationIds.prayer(i));
    }
    await ReminderStorage.setPrayerSlots(count);
    if (plan.renewAt case final at?) {
      await _notifications.scheduleOnce(
        notificationId: NotificationIds.renewal,
        name: 'renewReminders'.tr,
        at: at,
      );
    } else {
      await _notifications.cancelNotification(NotificationIds.renewal);
    }
    _lastPlan = signature;
  }

  /// هل يتبع الصلاة الآن؟ يلزمه مدينة / Follows prayers now? Needs a city
  bool followsPrayer(Reminder reminder) =>
      _prayers.place.value != null &&
      !reminder.isFixed &&
      reminder.prayers.isNotEmpty;

  /// موعده اليوم / Its time today
  TimeOfDay timeOf(Reminder reminder) {
    if (!followsPrayer(reminder)) return reminder.time;
    final prayer = _prayers.today?.of(reminder.prayers.first);
    return prayer == null
        ? reminder.time
        : TimeOfDay.fromDateTime(
            prayer.add(Duration(minutes: reminder.offset)));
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
  Reminder draftFor(Wird wird, {int id = -1, TimeOfDay? time}) {
    final usual = WirdReminder.of(wird);
    return Reminder(
      id: id,
      name: wird.title,
      wirdId: wird.id,
      time: time ?? usual?.time ?? TimeOfDay.now(),
      prayers: usual?.prayers ?? const [],
      offset: usual?.offset ?? 0,
    );
  }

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
  Future<void> edit(
    Reminder reminder, {
    String? name,
    TimeOfDay? time,
    int? offset,
    bool? isFixed,
    List<WirdTime>? prayers,
  }) async {
    reminder
      ..name = name ?? reminder.name
      ..time = time ?? reminder.time
      ..offset = (offset ?? reminder.offset).clamp(0, Reminder.maxOffset)
      ..isFixed = isFixed ?? reminder.isFixed
      ..prayers = prayers ?? reminder.prayers;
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

  /// كل تغيير يعيد خطة الصلاة، فقد يدخلها التذكير أو يخرج منها أو يزاحمها
  /// Any change replans prayers: a reminder may join, leave or take room
  Future<void> _schedule(Reminder reminder) async {
    if (!followsPrayer(reminder)) await _scheduleDaily(reminder);
    await _syncPrayers();
  }

  Future<void> _scheduleDaily(Reminder reminder) async {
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
    await _syncPrayers();
  }
}
