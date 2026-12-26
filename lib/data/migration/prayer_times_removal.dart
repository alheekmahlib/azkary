import 'package:get_storage/get_storage.dart';

import '../models/wird.dart';

/// يحوّل ما كان في 2.0.0 مع الصلاة إلى أوقات ثابتة يعدّلها المستخدم
/// Turns what followed prayers in 2.0.0 into set times the user can edit
///
/// يعمل قبل قراءة التذكيرات والأوراد. أما الإشعارات المجدولة فيلغيها
/// `ReminderController.syncSchedules`.
/// Runs before reminders and awrad are read; `ReminderController.syncSchedules`
/// cancels the notifications already scheduled.
class PrayerTimesRemoval {
  PrayerTimesRemoval([GetStorage? box]) : _box = box ?? GetStorage();

  static const String _doneKey = 'prayer_times_removed';
  static const String _remindersKey = 'reminders';
  static const String _awradKey = 'awrad';
  static const List<String> _oldKeys = [
    'prayer_place',
    'prayer_method',
    'prayer_madhab',
    'prayer_place_utc_offset',
    'reminders_prayer_slots',
    'reminders_legacy_schedules_cleared',
  ];

  /// أوقات تقريبية لأوراد المستخدم التي كانت مع صلاة واحدة
  /// Rough times for the user's awrad that followed one prayer
  static const Map<String, (int hour, int minute)> _times = {
    'fajr': (6, 0),
    'dhuhr': (13, 0),
    'asr': (16, 30),
    'maghrib': (19, 0),
    'isha': (21, 0),
  };

  final GetStorage _box;

  Future<void> run() async {
    if (_box.read<bool>(_doneKey) ?? false) return;
    final reminders = [
      for (final json in _maps(_remindersKey))
        // كان يأتي خمس مرات مع الصلوات، ولا وقت واحد يغني عنها
        // It came with all five prayers; no single time can stand for that
        if (json['wird'] != Wird.afterPrayer.id) _reminder(json),
    ];
    final reminded = {for (final r in reminders) r['wird']};
    final awrad = [
      for (final json in _maps(_awradKey))
        _times.containsKey(json['time'])
            ? {
                ...json,
                'time': (reminded.contains(json['id'])
                        ? WirdTime.fixed
                        : WirdTime.none)
                    .name,
              }
            : json,
    ];
    if (_box.hasData(_remindersKey)) await _box.write(_remindersKey, reminders);
    if (_box.hasData(_awradKey)) await _box.write(_awradKey, awrad);
    for (final key in _oldKeys) {
      await _box.remove(key);
    }
    await _box.write(_doneKey, true);
  }

  Iterable<Map<String, dynamic>> _maps(String key) =>
      (_box.read<List<dynamic>>(key) ?? const [])
          .map((json) => (json as Map).cast<String, dynamic>());

  /// لأوراد الحصن وقت محفوظ أصلاً، ووقت أوراد المستخدم كان الظهر دائماً
  /// Built-in awrad stored a fitting time; the user's own always stored noon
  static Map<String, dynamic> _reminder(Map<String, dynamic> json) {
    final result = {...json}
      ..remove('prayers')
      ..remove('offset')
      ..remove('fixed');
    final prayers = json['prayers'] as List? ?? const [];
    final isCustom = '${json['wird'] ?? ''}'.startsWith(Wird.customPrefix);
    if (!isCustom || json['fixed'] == true || prayers.length != 1) {
      return result;
    }
    final time = _times[prayers.single];
    return time == null
        ? result
        : {...result, 'hour': time.$1, 'minute': time.$2};
  }
}
