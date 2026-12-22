import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

import '../../core/time/day_clock.dart';
import '../../data/content/arabic_text.dart';
import '../../data/content/content_repository.dart';
import '../../data/models/wird.dart';
import '../../data/storage/favorites_repository.dart';
import '../../data/storage/progress_repository.dart';
import '../../data/storage/wird_repository.dart';
import '../reader/reading_collections.dart';
import '../reader/reading_session.dart';

/// حال الورد اليوم / Where a wird stands today
@immutable
class WirdStatus {
  const WirdStatus({
    required this.done,
    required this.total,
    required this.rounds,
    required this.neededRounds,
    required this.nextWords,
  });

  /// أذكار اكتملت من مجموعها / Dhikrs completed out of the total
  final int done;
  final int total;

  /// مرات القراءة لما يتكرر بعد كل صلاة / Reads of what repeats each prayer
  final int rounds;
  final int neededRounds;

  /// أول كلمات الذكر التالي / First words of the next dhikr
  final String nextWords;

  bool get isRepeated => neededRounds > 1;

  bool get isComplete => rounds >= neededRounds;

  bool get isStarted => !isComplete && (done > 0 || rounds > 0);

  /// ما يمتلئ من الشعار / How much of the wordmark fills
  double get fraction {
    if (isComplete) return 1;
    final current = total == 0 ? 0.0 : done / total;
    return (rounds + (current < 1 ? current : 0)) / neededRounds;
  }
}

/// الأوراد وحالها وإحصاءاتها / The awrad, their status and statistics
class WirdController extends GetxController with WidgetsBindingObserver {
  WirdController({
    required ContentRepository content,
    required FavoritesRepository favorites,
    required ProgressRepository progress,
    required WirdRepository repository,
  })  : _progress = progress,
        _repository = repository,
        _collections = ReadingCollections(content, favorites, repository);

  static WirdController get instance => Get.find<WirdController>();

  final ProgressRepository _progress;
  final WirdRepository _repository;
  final ReadingCollections _collections;

  late final RxList<Wird> custom = _repository.read().obs;

  /// يتبدل مع الوقت، ومنه «ورد هذه الساعة» / Moves with the clock
  late final Rx<DateTime> _now = _progress.now().obs;
  late final Worker _clock;

  @override
  void onInit() {
    super.onInit();
    _clock = ever(DayClock.changes, (_) => _now.refresh());
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void onClose() {
    _clock.dispose();
    WidgetsBinding.instance.removeObserver(this);
    super.onClose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) refreshTime();
  }

  void refreshTime() => _now.value = _progress.now();

  DateTime get now => _now.value;

  /// يوم القراءة، ويبدأ مع الفجر / The reading day, which starts at dawn
  DateTime get day => DayClock.dayOf(now);

  List<Wird> get all => [...Wird.daily, ...custom];

  Wird get current => wirdAt(now);

  /// ورد ساعة بعينها / The wird of a given time
  static Wird wirdAt(DateTime time) => switch (DayClock.periodOf(time)) {
        DayPart.fajr || DayPart.day => Wird.morning,
        DayPart.evening => Wird.evening,
        DayPart.night => Wird.sleep,
      };

  /// بقية أوراد اليوم بعد ورد هذه الساعة / The day's other awrad
  List<Wird> get others => [
        for (final wird in all)
          if (wird.id != current.id) wird,
      ];

  WirdStatus statusOf(Wird wird) {
    _progress.changes.value; // يربط القارئ بالتغيير / Subscribes the reader
    final items = _collections.find(wird.id)?.items ?? const <ReadingItem>[];
    final session = ReadingSession(items, counts: _progress.counts(wird.id));
    final done = [
      for (var i = 0; i < items.length; i++)
        if (session.isDone(i)) i,
    ].length;
    final next = session.nextIncomplete(from: 0) ?? 0;
    return WirdStatus(
      done: done,
      total: items.length,
      rounds: _progress.rounds(wird.id),
      neededRounds: ProgressRepository.roundsOf(wird.id),
      nextWords: items.isEmpty ? '' : ArabicText.opening(items[next].text),
    );
  }

  /// هل يوجد ما يُقرأ بهذا المعرّف؟ / Is there anything to read by this id?
  bool canRead(String id) => _collections.find(id)?.items.isNotEmpty ?? false;

  int countOf(Wird wird) => _collections.find(wird.id)?.items.length ?? 0;

  ReadingItem? itemOf(WirdItem item) => _collections.wirdItem(item);

  // الإحصاءات / Statistics

  /// الأوراد الأربعة المكتملة في يوم / The four completed on a day
  int dailyCompletedOn(DateTime day) {
    _progress.changes.value;
    final done = _progress.completedOn(day);
    return Wird.daily.where((w) => done.contains(w.id)).length;
  }

  /// من الأوراد الأربعة في سبعة أيام آخرها اليوم
  /// Of the four awrad over the seven days ending today
  (int done, int total) get lastWeek {
    final days = [
      for (var i = 0; i < DateTime.daysPerWeek; i++)
        DateTime(day.year, day.month, day.day - i),
    ];
    return (
      days.fold(0, (sum, day) => sum + dailyCompletedOn(day)),
      days.length * Wird.daily.length,
    );
  }

  bool _hasDhikr(DateTime day) => _progress.completedOn(day).isNotEmpty;

  int activeDays(Iterable<DateTime> days) {
    _progress.changes.value;
    return days.where(_hasDhikr).length;
  }

  /// أيام متتابعة تنتهي اليوم أو أمس، فاليوم لم ينته بعد
  /// Days in a row ending today or yesterday, as today is not over yet
  int get streak {
    _progress.changes.value;
    DateTime before(DateTime d) => DateTime(d.year, d.month, d.day - 1);
    var cursor = _hasDhikr(day) ? day : before(day);
    var count = 0;
    while (_hasDhikr(cursor)) {
      count++;
      cursor = before(cursor);
    }
    return count;
  }

  Wird? mostCompleted(Iterable<DateTime> days) {
    _progress.changes.value;
    final counts = <String, int>{};
    for (final day in days) {
      for (final id in _progress.completedOn(day)) {
        counts[id] = (counts[id] ?? 0) + 1;
      }
    }
    Wird? best;
    for (final wird in Wird.daily) {
      final count = counts[wird.id] ?? 0;
      if (count > (best == null ? 0 : counts[best.id]!)) best = wird;
    }
    return best;
  }

  // الأوراد المخصصة / Custom awrad

  Future<Wird> save({
    String? id,
    required String name,
    required WirdTime time,
    required List<WirdItem> items,
  }) async {
    final wird = Wird(
      id: id ?? await _repository.newId(),
      name: name,
      time: time,
      items: items,
    );
    await _repository.save(wird);
    custom.value = _repository.read();
    return wird;
  }

  Future<void> delete(Wird wird) async {
    await _repository.delete(wird.id);
    custom.value = _repository.read();
  }
}
