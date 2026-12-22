import '../../data/models/wird.dart';
import '../../presentation/controllers/reminder_model.dart';

/// إشعار واحد في موعده / One notification at its time
class ReminderSlot {
  const ReminderSlot(this.at, this.reminder);

  final DateTime at;
  final Reminder reminder;
}

/// ما يُجدول مع الصلاة للأيام القادمة / What to schedule with coming prayers
///
/// وقت الصلاة يتغير كل يوم فلا يصلح له إشعار متكرر، وiOS لا يحفظ إلا 64 إشعاراً
/// منتظراً. لهذا تُجدول خمسة أيام، وتُجدد عند كل فتح، وبعد آخرها إشعار يدعو إلى
/// فتح التطبيق.
/// Prayer times move daily, so a repeating schedule cannot follow them, and
/// iOS keeps only 64 pending. Five days are scheduled, refilled on every
/// launch, then one last notification invites the user to open the app.
class ReminderPlan {
  const ReminderPlan._(this.slots, this.renewAt);

  factory ReminderPlan.build({
    required DateTime now,
    required Iterable<Reminder> reminders,
    required DateTime? Function(DateTime day, WirdTime prayer) prayerTime,
    required int capacity,
  }) {
    final slots = <ReminderSlot>[];
    // يوم قبل اليوم وأيام بعد الخمسة: لعشاء بعد منتصف الليل، ولموعد التجديد
    // One day before for an Isha past midnight; two after for the renewal
    for (var i = -1; i <= days + 1; i++) {
      final day = DateTime(now.year, now.month, now.day + i);
      for (final reminder in reminders) {
        final times = [
          for (final prayer in reminder.prayers)
            if (prayerTime(day, prayer) case final time?)
              time.add(Duration(minutes: reminder.offset)),
        ];
        // حيث لا تُحسب المواقيت يبقى الوقت الثابت
        // The set time stands in where prayer times cannot be calculated
        if (times.isEmpty && reminder.prayers.length == 1) {
          times.add(DateTime(day.year, day.month, day.day, reminder.time.hour,
              reminder.time.minute));
        }
        slots.addAll([
          for (final at in times)
            if (at.isAfter(now)) ReminderSlot(at, reminder),
        ]);
      }
    }
    slots.sort((a, b) => a.at.compareTo(b.at));
    final end = DateTime(
        now.year, now.month, now.day + days, now.hour, now.minute, now.second);
    final kept = [
      for (final slot in slots.take(capacity < 0 ? 0 : capacity))
        if (slot.at.isBefore(end)) slot,
    ];
    return ReminderPlan._(
      kept,
      // موعد أول تذكير لم يُجدول / When the first unscheduled one was due
      kept.length < slots.length ? slots[kept.length].at : null,
    );
  }

  static const int days = 5;

  /// حد iOS للإشعارات المنتظرة / iOS limit of pending notifications
  static const int maxPending = 64;

  final List<ReminderSlot> slots;
  final DateTime? renewAt;
}
