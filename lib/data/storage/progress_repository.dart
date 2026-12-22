import 'package:get_storage/get_storage.dart';

import '../../core/time/day_clock.dart';

/// تقدّم القراءة لكل يوم، في حاوية مستقلة لأن كل كتابة تعيد حفظ الملف كله
/// Daily reading progress, in its own container as every write saves the file
///
/// العدّ مسجل لكل باب على حدة، لأن الذكر الواحد يرد في الصباح والمساء.
/// Counts are kept per collection: one dhikr can be in morning and evening.
class ProgressRepository {
  ProgressRepository({GetStorage? box, DateTime Function()? now})
      : _box = box ?? GetStorage(container),
        _now = now ?? DateTime.now;

  static const String container = 'progress';
  static const String _prefix = 'day_';
  static const String _counts = 'counts';
  static const String _done = 'done';

  final GetStorage _box;
  final DateTime Function() _now;

  String get today => DayClock.dayKey(_now());

  /// ما عُدّ من كل ذكر في هذا الباب اليوم / Today's counts for a collection
  Map<String, int> counts(String collectionId) => {
        for (final MapEntry(:key, :value)
            in ((_day(today)[_counts] as Map?)?[collectionId] as Map? ??
                    const {})
                .entries)
          key as String: value as int,
      };

  /// ما اكتمل في يوم ما، ومنه تُحسب الإحصاءات / Completed collections of a day
  Set<String> completed([String? day]) =>
      ((_day(day ?? today)[_done] as List?) ?? const []).cast<String>().toSet();

  Future<void> save(
    String collectionId,
    Map<String, int> counts, {
    required bool completed,
  }) async {
    final key = today;
    await _forgetOldCounts(key);
    final day = _day(key);
    await _box.write('$_prefix$key', {
      _counts: {...?day[_counts] as Map?, collectionId: counts},
      // إعادة القراءة أو التراجع بعد الإتمام لا يمحوان الإتمام
      // Reading again keeps the day's completion
      _done: {
        ...this.completed(key),
        if (completed) collectionId,
      }.toList(),
    });
  }

  Future<void> removeCompletion(String collectionId) async {
    final day = _day(today);
    await _box.write('$_prefix$today', {
      ...day,
      _done: completed().where((id) => id != collectionId).toList(),
    });
  }

  Map<String, dynamic> _day(String key) =>
      (_box.read<Map<dynamic, dynamic>>('$_prefix$key') ?? const {})
          .cast<String, dynamic>();

  /// العدّ يخص يومه، ولا يبقى من الأيام الماضية إلا ما اكتمل
  /// Counts belong to their day; past days keep only what was completed
  Future<void> _forgetOldCounts(String todayKey) async {
    for (final key in _box.getKeys<Iterable<String>>().toList()) {
      if (!key.startsWith(_prefix) || key == '$_prefix$todayKey') continue;
      final day = _box.read<Map<dynamic, dynamic>>(key) ?? const {};
      if (!day.containsKey(_counts)) continue;
      final done = day[_done] as List? ?? const [];
      done.isEmpty
          ? await _box.remove(key)
          : await _box.write(key, {_done: done});
    }
  }
}
