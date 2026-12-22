import 'package:flutter/material.dart' show TimeOfDay;
import 'package:get_storage/get_storage.dart';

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
  static const String _legacyClearedKey = 'reminders_legacy_schedules_cleared';

  /// هل أُلغيت جداول الإصدارات حتى 1.0.13؟ / Were pre-2.0 schedules cancelled?
  static bool get legacySchedulesCleared =>
      _box.read<bool>(_legacyClearedKey) ?? false;

  static Future<void> markLegacySchedulesCleared() =>
      _box.write(_legacyClearedKey, true);

  static Future<void> saveReminders(List<Reminder> reminders) =>
      _box.write(_storageKey, [for (final r in reminders) r.toJson()]);

  static Future<List<Reminder>> loadReminders() async => [
        for (final json in _box.read<List<dynamic>>(_storageKey) ?? const [])
          Reminder.fromJson((json as Map).cast<String, dynamic>()),
      ];
}
