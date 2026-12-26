import 'package:flutter/material.dart' show TimeOfDay;
import 'package:get_storage/get_storage.dart';

import '../../data/models/wird.dart';

/// تذكير يومي في وقت يحدده المستخدم / A daily reminder at the user's time
class Reminder {
  Reminder({
    required this.id,
    required this.time,
    required this.name,
    this.isEnabled = false,
    this.wirdId,
  });

  factory Reminder.fromJson(Map<String, dynamic> json) => Reminder(
        id: json['id'] as int,
        time:
            TimeOfDay(hour: json['hour'] as int, minute: json['minute'] as int),
        isEnabled: json['isEnabled'] as bool,
        name: json['name'] as String,
        wirdId: json['wird'] as String?,
      );

  /// أوقات مقترحة لأوراد الحصن حتى يغيّرها المستخدم
  /// Suggested times for the built-in awrad until the user changes them
  ///
  /// أذكار ما بعد الصلاة ليست هنا، فلا وقت واحد لها.
  /// The after-prayer adhkar are absent: no single time fits them.
  static final Map<String, TimeOfDay> suggested = {
    Wird.morning.id: const TimeOfDay(hour: 6, minute: 0),
    Wird.evening.id: const TimeOfDay(hour: 16, minute: 30),
    Wird.sleep.id: const TimeOfDay(hour: 21, minute: 30),
  };

  final int id;
  TimeOfDay time;
  bool isEnabled;
  String name;

  /// الورد الذي يذكّر به، أو null لتذكير حر / Its wird, or null when free
  final String? wirdId;

  Map<String, dynamic> toJson() => {
        'id': id,
        'hour': time.hour,
        'minute': time.minute,
        'isEnabled': isEnabled,
        'name': name,
        if (wirdId != null) 'wird': wirdId,
      };
}

/// تخزين التذكيرات / Reminders storage
class ReminderStorage {
  static final GetStorage _box = GetStorage();
  static const String _storageKey = 'reminders';
  static const String _oldClearedKey = 'reminders_old_schedules_cleared';

  /// هل أُلغيت جداول الإصدارات حتى 2.0.0؟ / Were schedules up to 2.0.0 cancelled?
  static bool get oldSchedulesCleared =>
      _box.read<bool>(_oldClearedKey) ?? false;

  static Future<void> markOldSchedulesCleared() =>
      _box.write(_oldClearedKey, true);

  static Future<void> saveReminders(List<Reminder> reminders) =>
      _box.write(_storageKey, [for (final r in reminders) r.toJson()]);

  static Future<List<Reminder>> loadReminders() async => [
        for (final json in _box.read<List<dynamic>>(_storageKey) ?? const [])
          Reminder.fromJson((json as Map).cast<String, dynamic>()),
      ];
}
