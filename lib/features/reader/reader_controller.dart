import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

import '../../core/theme/motion.dart';
import '../../data/storage/progress_repository.dart';
import '../../data/storage/settings_repository.dart';
import '../../presentation/controllers/appearance_controller.dart';
import 'reading_session.dart';

class ReaderController extends GetxController with WidgetsBindingObserver {
  ReaderController({
    required this.collection,
    required ProgressRepository progress,
    required SettingsRepository settings,
    String? startId,
  })  : _progress = progress,
        _settings = settings,
        _startId = startId {
    _open();
    // من البحث أو المفضلة يُفتح الذكر المطلوب ولو كان الباب مكتملاً
    // From search or favourites, open the dhikr even if all is complete
    showDone = session.isComplete && startId == null;
  }

  /// مهلة يرى فيها القارئ اكتمال العدّ قبل الانتقال
  /// A moment to see the count complete before moving on
  static const Duration advanceDelay = Duration(milliseconds: 260);
  static const Duration pageDuration = Duration(milliseconds: 240);

  final ReadingCollection collection;
  final ProgressRepository _progress;
  final SettingsRepository _settings;
  final String? _startId;

  late ReadingSession session;
  late String _day;
  late bool _completedBefore;
  late final PageController pages = PageController(initialPage: session.index);
  Timer? _advance;

  bool showDone = false;

  /// اكتمل في هذه الجلسة لا قبلها / Completed in this session, not before it
  bool finishedNow = false;

  String get title =>
      collection.title.isEmpty ? 'favorites'.tr : collection.title;

  late ReaderMode mode = _settings.readerMode;

  /// اتجاه آخر انتقال، ومنه حركة البطاقات / The last move's direction
  bool movedForward = true;

  final Completer<void> _closed = Completer();

  /// يكتمل حين تُغلق الشاشة تماماً / Completes once the screen is fully closed
  Future<void> get closed => _closed.future;

  bool get _isRepeated => ProgressRepository.roundsOf(collection.id) > 1;

  void _open({String? startId}) {
    _day = _progress.today;
    _completedBefore = _progress.completed().contains(collection.id);
    ReadingSession resume(Map<String, int> counts) => ReadingSession(
          collection.items,
          counts: counts,
          startId: startId ?? _startId,
        );
    session = resume(_progress.counts(collection.id));
    // أُتمت بعد صلاة وبقيت صلوات، فتبدأ من جديد
    // Finished after one prayer with more to come, so start afresh
    if (session.isComplete && !_completedBefore && _isRepeated) {
      session = resume(const {});
    }
  }

  @override
  void onInit() {
    super.onInit();
    WidgetsBinding.instance.addObserver(this);
    AppearanceController.instance.setReading(true);
  }

  @override
  void onClose() {
    WidgetsBinding.instance.removeObserver(this);
    AppearanceController.instance.setReading(false);
    _advance?.cancel();
    pages.dispose();
    _closed.complete();
    super.onClose();
  }

  /// من عاد إلى التطبيق في يوم جديد يبدأ ورده من أوله
  /// Coming back on a new day starts the reading over
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed || _progress.today == _day) return;
    _advance?.cancel();
    _open();
    showDone = false;
    _showPage(session.index);
    update();
  }

  void tap([int? at]) {
    if (_advance?.isActive ?? false) {
      // الذكر مكتمل وينتظر الانتقال؛ في القائمة لا انتظار
      // Complete and about to move on; list mode never waits
      if (at == null) return;
    }
    final result = session.tap(at);
    if (result == TapResult.ignored) return;
    if (result != TapResult.counted && _settings.haptics) {
      unawaited(HapticFeedback.mediumImpact());
    }
    _save();
    update();
    switch (result) {
      case TapResult.itemCompleted when mode != ReaderMode.list:
        // قد يعود إلى ذكر فات، وهو مع ذلك تقدّم
        // It may return to a skipped dhikr, which is still moving on
        _advance = Timer(
            advanceDelay, () => goTo(session.nextIncomplete()!, forward: true));
      case TapResult.itemCompleted:
        session.index = session.nextIncomplete()!;
        update();
      case TapResult.allCompleted:
        _advance = Timer(advanceDelay, () {
          showDone = true;
          finishedNow = true;
          update();
        });
      case TapResult.counted || TapResult.ignored:
        break;
    }
  }

  void undo() {
    if (!session.canUndo) return;
    _advance?.cancel();
    final wasComplete = session.isComplete;
    session.undo();
    movedForward = false;
    showDone = false;
    _save();
    if (wasComplete && !_completedBefore) {
      unawaited(_progress.removeCompletion(collection.id));
    }
    _showPage(session.index);
    update();
  }

  void restart() {
    _advance?.cancel();
    session.restart();
    movedForward = false;
    showDone = false;
    _completedBefore = _progress.completed().contains(collection.id);
    _save();
    _showPage(0);
    update();
  }

  void goTo(int index, {bool? forward}) {
    if (index < 0 || index >= session.items.length) return;
    _advance?.cancel();
    movedForward = forward ?? index > session.index;
    session.index = index;
    _showPage(index);
    update();
  }

  void next() => goTo(session.index + 1);

  void previous() => goTo(session.index - 1);

  /// سحب الصفحة باليد / The page was swiped
  void onPageChanged(int index) {
    if (index == session.index || _moving) return;
    _advance?.cancel();
    session.index = index;
    update();
  }

  void setMode(ReaderMode value) {
    if (value == mode) return;
    mode = value;
    _settings.setReaderMode(value);
    update();
    _showPage(session.index);
  }

  bool _moving = false;

  void _showPage(int index) {
    if (mode != ReaderMode.pages) return;
    if (!pages.hasClients) {
      // الصفحات تُبنى في الإطار التالي / The pages are built next frame
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (pages.hasClients) pages.jumpToPage(session.index);
      });
      return;
    }
    final distance = ((pages.page ?? 0) - index).abs();
    if (distance == 0) return;
    if (reduceMotion || distance > 1.5) {
      _moving = true;
      pages.jumpToPage(index);
      _moving = false;
      return;
    }
    _moving = true;
    pages
        .animateToPage(index, duration: pageDuration, curve: Curves.easeOut)
        .whenComplete(() => _moving = false);
  }

  void _save() => unawaited(_progress.save(
        collection.id,
        session.counts,
        completed: session.isComplete,
      ));
}
