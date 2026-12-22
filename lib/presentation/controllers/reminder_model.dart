import 'package:flutter/material.dart' show TimeOfDay;
import 'package:get_storage/get_storage.dart';

import '../../data/models/wird.dart';

class Reminder {
  Reminder({
    required this.id,
    required this.time,
    required this.name,
    this.isEnabled = false,
    this.wirdId,
    this.prayers = const [],
    this.offset = 0,
    this.isFixed = false,
  });

  factory Reminder.fromJson(Map<String, dynamic> json) {
    final wirdId = json['wird'] as String?;
    final usual = WirdReminder.usual[wirdId];
    final times = WirdTime.values.asNameMap();
    return Reminder(
      id: json['id'] as int,
      time: TimeOfDay(hour: json['hour'] as int, minute: json['minute'] as int),
      isEnabled: json['isEnabled'] as bool,
      name: json['name'] as String,
      wirdId: wirdId,
      prayers: switch (json['prayers']) {
        final List<dynamic> names => [
            for (final name in names)
              if (times[name] case final time?) time,
          ],
        _ => usual?.prayers ?? const [],
      },
      offset: json['offset'] as int? ?? usual?.offset ?? 0,
      isFixed: json['fixed'] as bool? ?? false,
    );
  }

  static const int maxOffset = 180;

  final int id;

  /// الوقت الثابت، ويُستعمل كذلك حتى تُحدد المدينة
  /// The set time, also used until a city is chosen
  TimeOfDay time;
  bool isEnabled;
  String name;

  /// الورد الذي يذكّر به، أو null لتذكير حر / Its wird, or null when free
  final String? wirdId;

  /// الصلوات التي يتبعها، وفارغة لما لا صلاة له
  /// The prayers it follows; empty when it has none
  List<WirdTime> prayers;

  /// دقائق بعد الصلاة / Minutes after the prayer
  int offset;

  /// اختار المستخدم وقتاً ثابتاً مع أن للورد صلاة
  /// The user chose a set time although the wird has a prayer
  bool isFixed;

  Map<String, dynamic> toJson() => {
        'id': id,
        'hour': time.hour,
        'minute': time.minute,
        'isEnabled': isEnabled,
        'name': name,
        if (wirdId != null) 'wird': wirdId,
        'prayers': [for (final prayer in prayers) prayer.name],
        'offset': offset,
        'fixed': isFixed,
      };
}

/// الموعد المعتاد لتذكير ورد / When a wird's reminder usually comes
class WirdReminder {
  const WirdReminder(this.prayers, {required this.offset, required this.time});

  /// أوراد الحصن. الوقت الثابت لمن لم يحدد مدينته
  /// The built-in awrad. The set time serves whoever has not chosen a city
  static const Map<String, WirdReminder> usual = {
    'cat-001': WirdReminder([WirdTime.fajr],
        offset: 20, time: TimeOfDay(hour: 6, minute: 0)),
    'cat-002': WirdReminder([WirdTime.asr],
        offset: 15, time: TimeOfDay(hour: 16, minute: 30)),
    'cat-029': WirdReminder([WirdTime.isha],
        offset: 90, time: TimeOfDay(hour: 21, minute: 30)),
    // خمس مرات في اليوم، فلا وقت ثابت لها / Five a day, so no set time
    'cat-027': WirdReminder([
      WirdTime.fajr,
      WirdTime.dhuhr,
      WirdTime.asr,
      WirdTime.maghrib,
      WirdTime.isha,
    ], offset: 5, time: TimeOfDay(hour: 12, minute: 30)),
  };

  static WirdReminder? of(Wird wird) =>
      usual[wird.id] ??
      (wird.time.isPrayer
          ? WirdReminder([wird.time],
              offset: 10, time: const TimeOfDay(hour: 12, minute: 0))
          : null);

  final List<WirdTime> prayers;
  final int offset;
  final TimeOfDay time;
}

/// تخزين التذكيرات / Reminders storage
class ReminderStorage {
  static final GetStorage _box = GetStorage();
  static const String _storageKey = 'reminders';
  static const String _legacyClearedKey = 'reminders_legacy_schedules_cleared';
  static const String _prayerSlotsKey = 'reminders_prayer_slots';

  /// هل أُلغيت جداول الإصدارات حتى 1.0.13؟ / Were pre-2.0 schedules cancelled?
  static bool get legacySchedulesCleared =>
      _box.read<bool>(_legacyClearedKey) ?? false;

  static Future<void> markLegacySchedulesCleared() =>
      _box.write(_legacyClearedKey, true);

  /// كم إشعاراً جُدول مع الصلاة، لإلغاء ما زاد / Scheduled prayer slots
  static int get prayerSlots => _box.read<int>(_prayerSlotsKey) ?? 0;

  static Future<void> setPrayerSlots(int count) =>
      _box.write(_prayerSlotsKey, count);

  static Future<void> saveReminders(List<Reminder> reminders) =>
      _box.write(_storageKey, [for (final r in reminders) r.toJson()]);

  static Future<List<Reminder>> loadReminders() async => [
        for (final json in _box.read<List<dynamic>>(_storageKey) ?? const [])
          Reminder.fromJson((json as Map).cast<String, dynamic>()),
      ];
}
