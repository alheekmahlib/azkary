import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:azkary/core/services/reader_requests.dart';
import 'package:azkary/core/widgets/kufi_logo_cells.dart';
import 'package:azkary/data/content/content_repository.dart';
import 'package:azkary/data/storage/progress_repository.dart';
import 'package:azkary/data/storage/settings_repository.dart';
import 'package:azkary/features/home_widgets/widget_sync.dart';
import 'package:azkary/features/reader/reader_controller.dart';
import 'package:azkary/features/shell/shell_controller.dart';
import 'package:azkary/features/shell/shell_screen.dart';
import 'package:azkary/presentation/controllers/appearance_controller.dart';
import 'package:azkary/presentation/controllers/azkary_controller.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import 'screen_harness.dart';

class _FakeHost implements WidgetHost {
  final List<Map<String, dynamic>> plans = [];
  final StreamController<Uri> tapped = StreamController();
  Object? failure;

  Map<String, dynamic> get plan => plans.last;
  List<dynamic> get wirds => plan['wirds'] as List;
  List<dynamic> get dhikrs => plan['dhikrs'] as List;

  /// ما يظهر في ساعة ما كما يختاره الودجت / What a widget picks for a time
  Map<String, dynamic> wirdAt(DateTime time) =>
      wirds.lastWhere((w) => (w['at'] as int) <= time.millisecondsSinceEpoch)
          as Map<String, dynamic>;

  @override
  Future<void> show(String plan) async {
    if (failure case final failure?) throw failure;
    plans.add(jsonDecode(plan) as Map<String, dynamic>);
  }

  @override
  Stream<Uri> get taps => tapped.stream;
}

void main() {
  setUpAll(setUpScreens);

  late _FakeHost host;

  Future<void> open(WidgetTester tester, DateTime now,
      {String lang = 'ar'}) async {
    ReaderRequests.take();
    host = _FakeHost();
    await openApp(
      tester,
      home: const ShellScreen(),
      now: now,
      lang: lang,
      before: () => Get
        ..put(ShellController())
        ..put(WidgetSync(
          content: Get.find<ContentRepository>(),
          progress: Get.find<ProgressRepository>(),
          host: host,
        )),
    );
    await tester.pump(WidgetSync.delay);
    await tester.pump();
  }

  Future<void> settle(WidgetTester tester) async {
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pumpAndSettle();
  }

  final morning = DateTime(2026, 12, 21, 9);

  testWidgets('the plan follows the day while the app is closed',
      (tester) async {
    await open(tester, morning);
    final now = host.wirdAt(morning);
    expect(now['title'], 'أذكار الصباح');
    expect(now['count'], '٢٤ ذكراً');
    expect(now['action'], 'ابدأ');
    expect(now['colors'], 'day');

    expect(host.wirdAt(DateTime(2026, 12, 21, 16))['title'], 'أذكار المساء');
    expect(host.wirdAt(DateTime(2026, 12, 21, 16))['colors'], 'evening');
    expect(host.wirdAt(DateTime(2026, 12, 22, 1))['title'], 'أذكار النوم');
    expect(host.wirdAt(DateTime(2026, 12, 22, 5))['colors'], 'fajr');
    expect(host.wirdAt(DateTime(2027, 1, 10, 5))['title'], 'أذكار الصباح');
  });

  testWidgets('the dhikr changes at midnight, and both lists are in order',
      (tester) async {
    await open(tester, morning);
    expect(host.dhikrs, hasLength(30));
    expect(host.dhikrs[1]['at'], DateTime(2026, 12, 22).millisecondsSinceEpoch);
    expect(host.dhikrs[0]['text'], isNot(host.dhikrs[1]['text']));
    for (final list in [host.wirds, host.dhikrs]) {
      final times = [for (final moment in list) moment['at'] as int];
      expect(times, [...times]..sort());
    }
  });

  testWidgets('progress shows today and starts afresh tomorrow',
      (tester) async {
    await open(tester, morning);
    final progress = Get.find<ProgressRepository>();
    final first = Get.find<ContentRepository>().category('cat-001')!.adhkar[0];
    await tester.runAsync(() =>
        progress.save('cat-001', {first.id: first.repeat}, completed: false));
    progress.changes.value++;
    await tester.pump(WidgetSync.delay);
    await tester.pump();
    expect(host.wirdAt(morning)['count'], '١ من ٢٤');
    expect(host.wirdAt(morning)['action'], 'أكمل');
    expect(host.wirdAt(morning)['progress'], closeTo(1 / 24, .001));
    expect(host.wirdAt(DateTime(2026, 12, 22, 9))['count'], '٢٤ ذكراً');

    await tester
        .runAsync(() => progress.save('cat-001', const {}, completed: true));
    progress.changes.value++;
    await tester.pump(WidgetSync.delay);
    await tester.pump();
    expect(host.wirdAt(morning)['count'], 'اكتملت');
    expect(host.wirdAt(morning)['action'], '');
    expect(host.wirdAt(morning)['progress'], 1);
  });

  testWidgets('quick taps update once, and leaving the app does not wait',
      (tester) async {
    await open(tester, morning);
    final progress = Get.find<ProgressRepository>();
    final before = host.plans.length;
    for (var i = 0; i < 5; i++) {
      progress.changes.value++;
    }
    await tester.pump();
    expect(host.plans, hasLength(before));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();
    expect(host.plans, hasLength(before + 1));
    await tester.pump(WidgetSync.delay * 2);
    expect(host.plans, hasLength(before + 1));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump(WidgetSync.delay);
  });

  testWidgets('chosen colours and language reach the widgets', (tester) async {
    await open(tester, morning);
    AppearanceController.instance.setMode(AppearanceMode.system);
    await tester.pump(WidgetSync.delay);
    await tester.pump();
    expect(host.wirds.map((w) => w['colors']).toSet(), {'system'});

    AzkaryController.instance.changeLocale('en');
    await tester.pumpAndSettle();
    await tester.pump(WidgetSync.delay);
    await tester.pump();
    expect(host.plan['rtl'], isFalse);
    expect(host.plan['label'], 'Current wird');
    expect(host.wirdAt(morning)['action'], 'Start');
  });

  testWidgets('tapping a widget opens what it shows', (tester) async {
    await open(tester, morning);
    host.tapped.add(Uri.parse(host.wirdAt(morning)['url'] as String));
    await settle(tester);
    await settle(tester);
    expect(Get.find<ReaderController>().collection.id, 'cat-001');

    // والقراءة مفتوحة / While a reader is open
    host.tapped.add(Uri.parse(host.dhikrs[0]['url'] as String));
    await settle(tester);
    await settle(tester);
    final reader = Get.find<ReaderController>();
    expect(reader.collection.id, startsWith('quran-'));
    expect(reader.collection.items[reader.session.index].text,
        host.dhikrs[0]['text']);
  });

  testWidgets('unknown links open nothing', (tester) async {
    await open(tester, morning);
    host.tapped
      ..add(Uri.parse('azkary://read?id=nope&homeWidget'))
      ..add(Uri.parse('azkary://other?id=cat-001&homeWidget'))
      ..add(Uri.parse('azkary://read?homeWidget'));
    await settle(tester);
    await settle(tester);
    expect(Get.isRegistered<ReaderController>(), isFalse);
  });

  testWidgets('a widget failure does not reach the reader', (tester) async {
    await open(tester, morning);
    host.failure = StateError('no widgets here');
    Get.find<ProgressRepository>().changes.value++;
    await tester.pump(WidgetSync.delay);
    expect(tester.takeException(), isNull);
  });

  test('the wordmark is the same in the app and both widgets', () {
    final cells = [
      for (final (x, y, isAccent) in kufiLogoCells) '$x $y $isAccent'
    ];
    List<String> read(String path) => [
          for (final m in RegExp(r'\((\d+), (\d+), (true|false)\)')
              .allMatches(File(path).readAsStringSync()))
            '${m[1]} ${m[2]} ${m[3]}',
        ];
    expect(read('ios/AzkaryWidgets/KufiLogo.swift'), cells);
    expect(
        read('android/app/src/main/kotlin/com/alheekmah/azkaryapp/KufiLogo.kt'),
        cells);
  });
}
