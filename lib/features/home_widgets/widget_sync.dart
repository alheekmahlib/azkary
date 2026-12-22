import 'dart:async';
import 'dart:convert';
import 'dart:developer';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:home_widget/home_widget.dart';

import '../../core/services/reader_requests.dart';
import '../../core/time/day_clock.dart';
import '../../data/content/content_repository.dart';
import '../../data/storage/progress_repository.dart';
import '../../presentation/controllers/appearance_controller.dart';
import '../../presentation/controllers/azkary_controller.dart';
import '../wird/wird_controller.dart';
import 'widget_plan.dart';

/// مخزن الودجت في النظام (يُستبدل في الاختبارات)
/// The system's widget store (faked in tests)
abstract interface class WidgetHost {
  Future<void> show(String plan);

  /// روابط ما لُمس، وأولها ما فتح التطبيق / Tapped links, the launch one first
  Stream<Uri> get taps;
}

class PlatformWidgetHost implements WidgetHost {
  static const String appGroup = 'group.com.alheekmah.azkaryapp';
  static const String planKey = 'plan';

  /// أسماء ثابتة، فتغييرها يحذف الودجت من شاشات المستخدمين
  /// Never rename: it would remove the widgets from people's screens
  static const List<String> _names = ['WirdNowWidget', 'DailyDhikrWidget'];

  late final Future<void> _ready = _setUp();

  Future<void> _setUp() async {
    if (Platform.isIOS) await HomeWidget.setAppGroupId(appGroup);
  }

  @override
  Future<void> show(String plan) async {
    await _ready;
    await HomeWidget.saveWidgetData(planKey, plan);
    for (final name in _names) {
      await HomeWidget.updateWidget(iOSName: name, androidName: name);
    }
  }

  @override
  Stream<Uri> get taps async* {
    await _ready;
    yield* HomeWidget.launches((uri) => uri);
  }
}

/// يُبقي ودجت الشاشة الرئيسية على حال الأوراد والمواقيت والألوان
/// Keeps the home screen widgets in step with awrad, prayer times and colours
class WidgetSync extends GetxController with WidgetsBindingObserver {
  WidgetSync({
    required ContentRepository content,
    required ProgressRepository progress,
    WidgetHost? host,
  })  : _content = content,
        _progress = progress,
        _host = host ?? PlatformWidgetHost();

  /// يجمع النقرات المتتابعة في تحديث واحد / Groups quick taps in one update
  static const Duration delay = Duration(seconds: 1);

  static bool get isSupported => Platform.isIOS || Platform.isAndroid;

  final ContentRepository _content;
  final ProgressRepository _progress;
  final WidgetHost _host;

  late final List<Worker> _workers;
  late final StreamSubscription<Uri> _taps;
  Timer? _timer;

  @override
  void onInit() {
    super.onInit();
    WidgetsBinding.instance.addObserver(this);
    void later(Object? _) => _schedule();
    _workers = [
      ever(_progress.changes, later),
      ever(DayClock.changes, later),
      ever(AppearanceController.instance.mode, later),
      ever(AzkaryController.instance.initialLang, later),
    ];
    _taps = _host.taps.listen(_open, onError: _logError);
    _schedule();
  }

  @override
  void onClose() {
    WidgetsBinding.instance.removeObserver(this);
    for (final worker in _workers) {
      worker.dispose();
    }
    unawaited(_taps.cancel());
    _timer?.cancel();
    super.onClose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.resumed:
        _schedule();
      // قبل أن يرى المستخدم شاشته الرئيسية / Before the home screen shows
      case AppLifecycleState.inactive when _timer?.isActive ?? false:
        unawaited(push());
      case _:
        break;
    }
  }

  void _schedule() {
    _timer?.cancel();
    _timer = Timer(delay, () => unawaited(push()));
  }

  Future<void> push() async {
    _timer?.cancel();
    final plan = WidgetPlan.build(
      awrad: WirdController.instance,
      appearance: AppearanceController.instance,
      content: _content,
      now: _progress.now(),
    );
    try {
      await _host.show(jsonEncode(plan));
    } catch (e) {
      _logError(e);
    }
  }

  void _open(Uri uri) {
    final id = uri.queryParameters['id'];
    if (uri.host != 'read' || id == null) return;
    ReaderRequests.open((id: id, startId: uri.queryParameters['start']));
  }

  // عطل الودجت لا يمس القراءة / A widget failure never affects reading
  void _logError(Object error) =>
      log('Home widgets: $error', name: 'WidgetSync');
}
