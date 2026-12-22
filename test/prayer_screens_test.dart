import 'dart:async';

import 'package:azkary/core/routes/app_routes.dart';
import 'package:azkary/core/services/notification_ids.dart';
import 'package:azkary/core/services/reader_requests.dart';
import 'package:azkary/data/models/place.dart';
import 'package:azkary/data/models/wird.dart';
import 'package:azkary/features/prayers/device_location.dart';
import 'package:azkary/features/prayers/place_screen.dart';
import 'package:azkary/features/prayers/prayer_controller.dart';
import 'package:azkary/features/prayers/prayer_times_screen.dart';
import 'package:azkary/features/reader/reader_controller.dart';
import 'package:azkary/features/reminders/reminders_screen.dart';
import 'package:azkary/features/reminders/wird_reminder_sheet.dart';
import 'package:azkary/features/shell/shell_controller.dart';
import 'package:azkary/features/today/hijri_controller.dart';
import 'package:azkary/features/today/today_screen.dart';
import 'package:azkary/features/wird/wird_controller.dart';
import 'package:azkary/features/wird/wird_screen.dart';
import 'package:azkary/core/widgets/app_widgets.dart';
import 'package:azkary/data/storage/progress_repository.dart';
import 'package:azkary/presentation/controllers/reminder_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import 'screen_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(setUpScreens);

  final now = DateTime(2026, 12, 21, 9);

  /// مدينة على خط الجهاز الزمني / A city on the machine's own meridian
  Place city() {
    final makkah = cities.search('مكة').first.toPlace();
    return Place(
      name: makkah.name,
      arabicName: makkah.arabicName,
      latitude: makkah.latitude,
      longitude: now.timeZoneOffset.inMinutes / 4,
      method: makkah.method,
      madhab: makkah.madhab,
    );
  }

  Future<void> settle(WidgetTester tester) async {
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pumpAndSettle();
  }

  testWidgets('choosing a city ties the awrad to their prayers',
      (tester) async {
    await openApp(tester, home: const RemindersScreen(), now: now);
    await settle(tester);
    expect(find.text('نذكّرك مع الصلاة'), findsOneWidget);
    // بلا مدينة لا وقت لأذكار بعد الصلاة / No city, no after-prayer row
    expect(find.text(Wird.afterPrayer.title), findsNothing);

    await tester.tap(find.text('حدد مدينتك'));
    await settle(tester);
    await tester.enterText(find.byType(TextField), 'مكه');
    await settle(tester);
    await tester.tap(find.text('مكة المكرمة'));
    await settle(tester);

    expect(find.text('تقويم أم القرى'), findsOneWidget);
    expect(find.text('بعد الفجر بـ٢٠ دقيقة'), findsOneWidget);
    expect(find.text('بعد كل صلاة بـ٥ دقائق'), findsOneWidget);
    expect(find.text('٥ مرات'), findsOneWidget);
  });

  testWidgets('minutes after the prayer are changed from the sheet',
      (tester) async {
    await openApp(tester,
        home: const RemindersScreen(), now: now, place: city());
    await settle(tester);
    await tester.tap(find.text(Wird.morning.title));
    await settle(tester);
    await tester.tap(find.byIcon(Icons.remove));
    await tester.pump();
    expect(find.text('بعد الفجر بـ١٥ دقيقة'), findsOneWidget);
    await tester.tap(find.text('احفظ التذكير'));
    await settle(tester);
    expect(find.text('بعد الفجر بـ١٥ دقيقة'), findsOneWidget);

    await tester.tap(find.byType(SquareSwitch).first);
    await settle(tester);
    expect(notifications.once, hasLength(6));
    expect(notifications.scheduled[NotificationIds.prayer(0)],
        endsWith('>${Wird.morning.id}'));

    // وقت ثابت ينقله إلى قسمه / A set time moves it to its section
    await tester.tap(find.text(Wird.morning.title));
    await settle(tester);
    await tester.tap(find.text('بوقت ثابت').last);
    await tester.pump();
    await tester.tap(find.text('احفظ التذكير'));
    await settle(tester);
    expect(notifications.once, isEmpty);
    expect(notifications.scheduled, hasLength(1));
  });

  testWidgets('a refused location says so and leaves the search',
      (tester) async {
    await openApp(tester, home: const PlaceScreen(), now: now);
    location.failure = LocationFailure.blocked;
    await tester.tap(find.text('استخدم موقعي التقريبي'));
    await settle(tester);
    expect(find.textContaining('الموقع غير مسموح'), findsOneWidget);
    await tester.tap(find.text('افتح إعدادات الجهاز'));
    expect(location.settingsOpened, 1);
    expect(PrayerController.instance.place.value, isNull);
  });

  testWidgets('the method is chosen, and the country’s is marked',
      (tester) async {
    await openApp(tester,
        home: const PrayerTimesScreen(), now: now, place: city());
    await tester.tap(find.text('طريقة الحساب'));
    await settle(tester);
    expect(find.text('المتبع في بلدك'), findsOneWidget);
    await tester.tap(find.text('رابطة العالم الإسلامي'));
    await settle(tester);
    expect(find.text('رابطة العالم الإسلامي'), findsOneWidget);
    expect(find.text('المغرب'), findsOneWidget);
  });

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

  testWidgets('dawn is announced only once Fajr is in', (tester) async {
    await openApp(tester,
        home: const TodayScreen(),
        now: DateTime(2026, 12, 21, 5),
        place: city());
    expect(find.textContaining('الفجر،'), findsNothing);
    expect(WirdController.instance.current, Wird.sleep);
  });

  testWidgets('the Hijri day begins at Maghrib', (tester) async {
    await openApp(tester,
        home: const TodayScreen(),
        now: DateTime(2026, 12, 21, 22),
        place: city());
    expect(HijriController.instance.hijriDay, DateTime(2026, 12, 22));
    expect(find.textContaining('ليلة الثلاثاء'), findsOneWidget);
    expect(WirdController.instance.current, Wird.sleep);
  });

  testWidgets('the week’s share is shown once there is one', (tester) async {
    await openApp(tester, home: const WirdScreen(), now: now);
    expect(find.textContaining('في آخر سبعة أيام'), findsNothing);
    await tester.runAsync(() => Get.find<ProgressRepository>()
        .save(Wird.morning.id, const {}, completed: true));
    await settle(tester);
    expect(find.text('أتممت ١ من ٢٨ ورداً في آخر سبعة أيام'), findsOneWidget);
  });

  group('layouts', () {
    for (final (size, scale) in [
      (const Size(320, 640), 1.0),
      (const Size(320, 640), 2.0),
      (const Size(1024, 768), 1.0),
    ]) {
      for (final lang in ['ar', 'en', 'es']) {
        testWidgets('$lang ${size.width} x$scale', (tester) async {
          Future<void> open(Widget home) async {
            await openApp(tester,
                home: home,
                now: now,
                place: city(),
                size: size,
                textScale: scale,
                lang: lang);
            await settle(tester);
            expect(tester.takeException(), isNull, reason: '$home');
          }

          await open(const PrayerTimesScreen());
          await open(const PlaceScreen());
          await tester.enterText(find.byType(TextField), 'san');
          await settle(tester);
          await open(const RemindersScreen());
          final wird = Wird.morning;
          showWirdReminderSheet(
              Get.context!, wird, ReminderController.instance.draftFor(wird));
          await settle(tester);
          expect(tester.takeException(), isNull);
        });
      }
    }
  });
}
