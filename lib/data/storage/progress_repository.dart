import 'package:get/get.dart';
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
  static const String _rounds = 'rounds';

  /// ما يُقرأ أكثر من مرة في اليوم: أذكار ما بعد الصلوات الخمس
  /// Read several times a day: the adhkar after each of the five prayers
  static const Map<String, int> _dailyRounds = {'cat-027': 5};

  static int roundsOf(String collectionId) => _dailyRounds[collectionId] ?? 1;

  /// يزيد مع كل حفظ، فتتحدث الشاشات التي تعرض التقدم
  /// Grows with every write so screens showing progress refresh
  final RxInt changes = 0.obs;

  final GetStorage _box;
  final DateTime Function() _now;

  DateTime now() => _now();

  /// يوم القراءة، ويبدأ مع الفجر / The reading day, which starts at dawn
  DateTime get day => DayClock.dayOf(_now());

  String get today => DayClock.keyOf(day);

  /// ما عُدّ من كل ذكر في هذا الباب اليوم / Today's counts for a collection
  Map<String, int> counts(String collectionId) => {
        for (final MapEntry(:key, :value)
            in ((_day(today)[_counts] as Map?)?[collectionId] as Map? ??
                    const {})
                .entries)
          key as String: value as int,
      };

  /// ما اكتمل في يوم ما، ومنه تُحسب الإحصاءات / Completed collections of a day
  Set<String> completed([String? key]) =>
      ((_day(key ?? today)[_done] as List?) ?? const []).cast<String>().toSet();

  Set<String> completedOn(DateTime day) => completed(DayClock.keyOf(day));

  /// كم مرة قُرئ كاملاً اليوم / How many times it was fully read today
  int rounds(String collectionId) => completed().contains(collectionId)
      ? roundsOf(collectionId)
      : (_day(today)[_rounds] as Map?)?[collectionId] as int? ?? 0;

  Future<void> save(
    String collectionId,
    Map<String, int> counts, {
    required bool completed,
  }) async {
    final key = today;
    await _forgetOldCounts(key);
    final day = _day(key);
    final needed = roundsOf(collectionId);
    final read = (rounds(collectionId) + (completed ? 1 : 0)).clamp(0, needed);
    await _box.write('$_prefix$key', {
      _counts: {...?day[_counts] as Map?, collectionId: counts},
      _rounds: {
        ...?day[_rounds] as Map?,
        if (needed > 1) collectionId: read,
      },
      // إعادة القراءة أو التراجع بعد الإتمام لا يمحوان الإتمام
      // Reading again keeps the day's completion
      _done: {
        ...this.completed(key),
        if (completed && read >= needed) collectionId,
      }.toList(),
    });
    changes.value++;
  }

  Future<void> removeCompletion(String collectionId) async {
    final day = _day(today);
    final read = rounds(collectionId);
    await _box.write('$_prefix$today', {
      ...day,
      if (roundsOf(collectionId) > 1)
        _rounds: {
          ...?day[_rounds] as Map?,
          collectionId: read > 0 ? read - 1 : 0,
        },
      _done: completed().where((id) => id != collectionId).toList(),
    });
    changes.value++;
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
