import 'dart:async';

import 'package:azkary/core/routes/app_routes.dart';
import 'package:azkary/core/services/reader_requests.dart';
import 'package:azkary/data/models/wird.dart';
import 'package:azkary/data/storage/progress_repository.dart';
import 'package:azkary/features/reader/reader_controller.dart';
import 'package:azkary/features/shell/shell_controller.dart';
import 'package:azkary/features/wird/wird_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import 'screen_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(setUpScreens);

  final now = DateTime(2026, 12, 21, 9);

  Future<void> settle(WidgetTester tester) async {
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pumpAndSettle();
  }

  testWidgets('a tapped reminder opens its wird once', (tester) async {
    ReaderRequests.notificationTapped({'type': 'reminder', 'wird': 'cat-002'});
    await openApp(tester, now: now);
    Get.put(ShellController());
    await tester.pumpWidget(tester.widget(find.byType(GetMaterialApp)));
    tester.binding.scheduleFrame();
    await settle(tester);
    expect(Get.currentRoute, startsWith(AppRoutes.reader));
    expect(Get.parameters['id'], 'cat-002');

    Get.back<void>();
    await settle(tester);
    // وما لا ورد له لا يفتح شيئاً / Unknown awrad open nothing
    ReaderRequests.notificationTapped({'type': 'reminder', 'wird': 'wird-99'});
    ReaderRequests.notificationTapped({'type': 'post', 'wird': 'cat-001'});
    await settle(tester);
    expect(Get.currentRoute, isNot(startsWith(AppRoutes.reader)));
  });

  testWidgets('a tapped reminder replaces the open reading', (tester) async {
    await openApp(tester, now: now);
    Get.put(ShellController());
    tester.binding.scheduleFrame();
    await settle(tester);
    unawaited(openReader('cat-001'));
    await settle(tester);
    final first = Get.find<ReaderController>();
    expect(first.collection.id, 'cat-001');

    ReaderRequests.notificationTapped({'type': 'reminder', 'wird': 'cat-002'});
    await settle(tester);
    await settle(tester);
    expect(Get.find<ReaderController>().collection.id, 'cat-002');

    // ولمس تذكير الورد المفتوح لا يقطع القراءة
    // Tapping the open wird's reminder does not interrupt it
    final open = Get.find<ReaderController>();
    ReaderRequests.notificationTapped({'type': 'reminder', 'wird': 'cat-002'});
    await settle(tester);
    expect(Get.find<ReaderController>(), same(open));

    Get.back<void>();
    await settle(tester);
    expect(Get.isRegistered<ReaderController>(), isFalse);
  });

  testWidgets('the week’s share is shown once there is one', (tester) async {
    await openApp(tester, home: const WirdScreen(), now: now);
    expect(find.textContaining('في آخر سبعة أيام'), findsNothing);
    await tester.runAsync(() => Get.find<ProgressRepository>()
        .save(Wird.morning.id, const {}, completed: true));
    await settle(tester);
    expect(find.text('أتممت ١ من ٢٨ ورداً في آخر سبعة أيام'), findsOneWidget);
  });
}
