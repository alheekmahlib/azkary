/// ذكر في جلسة قراءة / One dhikr in a reading session
class ReadingItem {
  const ReadingItem({
    required this.id,
    required this.text,
    this.repeat = 1,
    this.quranFont = false,
    this.lead,
    this.virtue,
    this.source,
    this.grading,
    this.origin,
    this.categoryId,
  });

  final String id;
  final String text;
  final int repeat;
  final bool quranFont;
  final String? virtue;
  final String? source;
  final String? grading;

  /// تسبق الآية بخط الذكر، كالاستعاذة / Precedes the ayah in the dhikr font
  final String? lead;

  /// النص كاملاً للمشاركة / The whole text, for sharing
  String get fullText => lead == null ? text : '$lead\n$text';

  /// الباب أو السورة التي أُخذ منها / The category or surah it came from
  final String? origin;
  final String? categoryId;

  ReadingItem withRepeat(int value) => ReadingItem(
        id: id,
        text: text,
        repeat: value,
        quranFont: quranFont,
        lead: lead,
        virtue: virtue,
        source: source,
        grading: grading,
        origin: origin,
        categoryId: categoryId,
      );
}

/// ما يُقرأ متتابعاً: باب أو سورة أو المفضلة
/// What is read in sequence: a category, a surah or the favourites
class ReadingCollection {
  const ReadingCollection({
    required this.id,
    required this.title,
    required this.items,
  });

  final String id;
  final String title;
  final List<ReadingItem> items;
}

enum TapResult { ignored, counted, itemCompleted, allCompleted }

/// منطق العدّ والتنقل والتراجع، بلا واجهة ولا تخزين
/// Counting, moving and undoing, with no UI or storage
class ReadingSession {
  ReadingSession(this.items,
      {Map<String, int> counts = const {}, String? startId})
      : _counts = [
          for (final item in items)
            (counts[item.id] ?? 0).clamp(0, item.repeat),
        ] {
    final requested =
        startId == null ? -1 : items.indexWhere((i) => i.id == startId);
    index = requested >= 0 ? requested : (nextIncomplete(from: 0) ?? 0);
  }

  final List<ReadingItem> items;
  final List<int> _counts;

  /// مواضع العدّات في هذه الجلسة، ليعيد التراجع آخرها
  /// Where each count of this session happened, so undo reverts the last one
  final List<int> _history = [];

  late int index;

  ReadingItem get current => items[index];

  int countAt(int i) => _counts[i];

  int get count => _counts[index];

  bool isDone(int i) => _counts[i] >= items[i].repeat;

  bool get isComplete {
    for (var i = 0; i < items.length; i++) {
      if (!isDone(i)) return false;
    }
    return items.isNotEmpty;
  }

  bool get canUndo => _undoTarget != null;

  Map<String, int> get counts => {
        for (final (i, item) in items.indexed)
          if (_counts[i] > 0) item.id: _counts[i],
      };

  TapResult tap([int? at]) {
    if (at != null) index = at;
    if (isDone(index)) return TapResult.ignored;
    _counts[index]++;
    _history.add(index);
    if (!isDone(index)) return TapResult.counted;
    return isComplete ? TapResult.allCompleted : TapResult.itemCompleted;
  }

  /// أول ذكر لم يكتمل بعد الموضع، ثم من البداية
  /// The first incomplete dhikr after a position, then from the start
  int? nextIncomplete({int? from}) {
    final start = from ?? index + 1;
    for (var step = 0; step < items.length; step++) {
      final i = (start + step) % items.length;
      if (!isDone(i)) return i;
    }
    return null;
  }

  void undo() {
    final target = _undoTarget;
    if (target == null) return;
    if (_history.isNotEmpty) _history.removeLast();
    _counts[target]--;
    index = target;
  }

  /// بعد استئناف القراءة لا سجل، فالتراجع عن الذكر الحالي ثم الذي قبله
  /// After resuming there is no history: undo this dhikr, then earlier ones
  int? get _undoTarget {
    if (_history.isNotEmpty) return _history.last;
    for (var i = index; i >= 0; i--) {
      if (_counts[i] > 0) return i;
    }
    return null;
  }

  void restart() {
    _counts.fillRange(0, _counts.length, 0);
    _history.clear();
    index = 0;
  }
}
