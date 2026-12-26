import 'dart:async';

import 'package:azkary/core/routes/app_routes.dart';
import 'package:azkary/core/widgets/app_widgets.dart';
import 'package:azkary/core/widgets/kufi_logo.dart';
import 'package:azkary/core/widgets/time_sheet.dart';
import 'package:azkary/data/models/wird.dart';
import 'package:azkary/data/storage/progress_repository.dart';
import 'package:azkary/features/about/about_screen.dart';
import 'package:azkary/features/reminders/reminders_screen.dart';
import 'package:azkary/features/settings/settings_controller.dart';
import 'package:azkary/features/settings/settings_screen.dart';
import 'package:azkary/features/shell/shell_controller.dart';
import 'package:azkary/features/shell/shell_screen.dart';
import 'package:azkary/features/today/today_screen.dart';
import 'package:azkary/features/welcome/welcome_screen.dart';
import 'package:azkary/features/wird/hijri_month.dart';
import 'package:azkary/features/wird/wird_controller.dart';
import 'package:azkary/features/wird/wird_screen.dart';
import 'package:azkary/presentation/controllers/azkary_controller.dart';
import 'package:azkary/presentation/controllers/reminder_controller.dart';
import 'package:azkary/presentation/screens/feedback/feedback.dart';
import 'package:azkary/presentation/screens/local_notification/local_notification.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import 'screen_harness.dart';

/// صباح يوم أحد / A Sunday morning
final _morning = DateTime(2026, 12, 20, 9);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(setUpScreens);

  Future<void> tapText(WidgetTester tester, String text) async {
    await tester.ensureVisible(find.text(text).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text(text).first);
    await tester.pumpAndSettle();
  }

  group('HijriMonth', () {
    test('covers the month exactly, whatever the shift', () {
      for (var offset = 0; offset < 400; offset += 7) {
        for (final shift in [-2, 0, 2]) {
          final today = DateTime(2026, 1, 1 + offset);
          final month = HijriMonth.around(today, shift);
          expect(month.days.length, inInclusiveRange(29, 30));
          expect(month.days[month.todayIndex], today);
          expect(month.leadingBlanks, month.days.first.weekday % 7);
        }
      }
    });
  });

  testWidgets('Today opens the wird of the hour and shows its progress',
      (tester) async {
    await openApp(tester, home: const TodayScreen(), now: _morning);
    await tester.pumpAndSettle();
    expect(find.text('أذكار الصباح'), findsOneWidget);
    expect(find.textContaining('تبدأ بـ'), findsOneWidget);

    await tester.runAsync(() => Get.find<ProgressRepository>()
        .save('cat-001', {'hisn-020': 99}, completed: false));
    await tester.pumpAndSettle();
    expect(find.text('أكمل'), findsOneWidget);

    await tester.runAsync(() => Get.find<ProgressRepository>()
        .save('cat-001', const {}, completed: true));
    await tester.pumpAndSettle();
    expect(find.text('اكتمل ورد هذا الوقت'), findsOneWidget);
    expect(tester.widget<KufiLogo>(find.byType(KufiLogo).first).progress, 1);
  });

  testWidgets('the evening and the night have their own wird', (tester) async {
    for (final (hour, title) in [(17, 'أذكار المساء'), (23, 'أذكار النوم')]) {
      await openApp(tester,
          home: const TodayScreen(), now: DateTime(2026, 12, 20, hour));
      expect(WirdController.instance.current.title, title);
    }
  });

  testWidgets('adhkar after prayer complete on the fifth read', (tester) async {
    await openApp(tester, home: const WirdScreen(), now: _morning);
    final progress = Get.find<ProgressRepository>();
    final wird = WirdController.instance;
    for (var i = 1; i <= 5; i++) {
      await tester
          .runAsync(() => progress.save('cat-027', const {}, completed: true));
      final status = wird.statusOf(Wird.afterPrayer);
      expect((status.rounds, status.isComplete), (i, i == 5));
    }
    expect(wird.dailyCompletedOn(wird.day), 1);
    expect(wird.streak, 1);
    expect(wird.mostCompleted([wird.day])?.id, 'cat-027');
  });

  testWidgets('the month tells about the picked day', (tester) async {
    await openApp(tester, home: const WirdScreen(), now: _morning);
    await tester.pumpAndSettle();
    expect(find.textContaining('لم يكتمل ورد بعد'), findsOneWidget);
    await tester.runAsync(() => Get.find<ProgressRepository>()
        .save('cat-001', const {}, completed: true));
    await tester.pumpAndSettle();
    expect(find.textContaining('ورد واحد من ٤'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel(RegExp('^١ رجب')));
    await tester.pumpAndSettle();
    expect(find.textContaining('بلا أوراد'), findsOneWidget);

    SettingsController.instance.setShowStats(false);
    await tester.pumpAndSettle();
    expect(find.text('أيام ذكر'), findsNothing);
  });

  testWidgets('a wird is built, read, edited and deleted', (tester) async {
    await openApp(tester, home: const WirdScreen(), now: _morning);
    await tester.pumpAndSettle();
    await tapText(tester, 'ورد جديد');

    await tapText(tester, 'احفظ الورد');
    expect(find.text('اكتب اسماً للورد'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'وردي');
    await tapText(tester, 'احفظ الورد');
    expect(find.text('أضف ذكراً واحداً على الأقل'), findsOneWidget);

    await tapText(tester, 'أضف ذكراً');
    await tapText(tester, shipped.allCategories.first.title);
    final marks = find.byType(SquareMark);
    await tester.tap(marks.at(0));
    await tester.tap(marks.at(1));
    await tester.pumpAndSettle();
    await tapText(tester, 'أضف إلى الورد (٢)');
    await tester.tap(find.byTooltip('زيادة مرة').first);
    await tester.pumpAndSettle();
    await tapText(tester, 'احفظ الورد');

    final wird = WirdController.instance.custom.single;
    expect(
        (wird.title, wird.time, wird.items.length), ('وردي', WirdTime.none, 2));
    expect(WirdController.instance.itemOf(wird.items.first)!.repeat,
        wird.items.first.repeat);
    await tester.scrollUntilVisible(find.text('ذكران'), 200,
        scrollable: find.byType(Scrollable).first);

    await tester.tap(find.byTooltip('عدّل وردي'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('احذف الورد'), 200,
        scrollable: find.byType(Scrollable).first);
    await tapText(tester, 'احذف الورد');
    await tester.tap(find.widgetWithText(FilledButton, 'احذف الورد'));
    await tester.pumpAndSettle();
    expect(WirdController.instance.custom, isEmpty);
    expect(find.byType(WirdScreen), findsOneWidget);
  });

  testWidgets('a fixed time reminds, and leaves with the wird', (tester) async {
    await openApp(tester, home: const WirdScreen(), now: _morning);
    await tester.pumpAndSettle();
    await tapText(tester, 'ورد جديد');
    await tester.enterText(find.byType(TextField), 'وردي');
    await tapText(tester, 'وقت محدد');
    await tapText(tester, 'تم');
    expect(find.textContaining('نذكّرك به كل يوم'), findsOneWidget);
    await tapText(tester, 'أضف ذكراً');
    await tapText(tester, shipped.allCategories.first.title);
    await tester.tap(find.byType(SquareMark).first);
    await tester.pumpAndSettle();
    await tapText(tester, 'أضف إلى الورد (١)');
    await tapText(tester, 'احفظ الورد');
    final wird = WirdController.instance.custom.single;
    expect(ReminderController.instance.forWird(wird.id)!.isEnabled, isTrue);
    expect(notifications.scheduled, hasLength(1));
  });

  testWidgets('a refused permission explains itself', (tester) async {
    await openApp(tester, home: const RemindersScreen(), now: _morning);
    await tester.pumpAndSettle();
    expect(find.text('الإشعارات موقوفة'), findsNothing);
    notifications.allowed = false;
    await tester.tap(find.byType(SquareSwitch).first);
    await tester.pumpAndSettle();
    expect(find.text('الإشعارات موقوفة'), findsOneWidget);
    expect(notifications.scheduled, isEmpty);
    await tapText(tester, 'افتح إعدادات الجهاز');
    expect(notifications.settingsOpened, 1);
  });

  testWidgets('the time sheet turns hours, minutes and the period',
      (tester) async {
    for (final (lang, start, hourUp, period, expected) in [
      (
        'ar',
        const TimeOfDay(hour: 11, minute: 59),
        1,
        'م',
        const TimeOfDay(hour: 12, minute: 0)
      ),
      (
        'en',
        const TimeOfDay(hour: 23, minute: 59),
        1,
        'AM',
        const TimeOfDay(hour: 0, minute: 0)
      ),
      (
        'es',
        const TimeOfDay(hour: 23, minute: 59),
        1,
        null,
        const TimeOfDay(hour: 0, minute: 0)
      ),
    ]) {
      await openApp(tester, home: const Scaffold(), lang: lang, now: _morning);
      TimeOfDay? picked;
      unawaited(pickTime(tester.element(find.byType(Scaffold)), start)
          .then((time) => picked = time));
      await tester.pumpAndSettle();
      final wheels = find.byType(ListWheelScrollView);
      for (var i = 0; i < 2; i++) {
        final wheel = tester.widget<ListWheelScrollView>(wheels.at(i));
        (wheel.controller! as FixedExtentScrollController).jumpToItem(
            (i == 0 ? start.hour % (lang == 'es' ? 24 : 12) : 59) + hourUp);
      }
      await tester.pumpAndSettle();
      if (period != null) await tapText(tester, period);
      await tester.tap(find.byType(FilledButton));
      await tester.pumpAndSettle();
      expect(picked, expected);
    }
  });

  testWidgets('an announcement opens and is read', (tester) async {
    await openApp(tester, home: const SettingsScreen(), now: _morning);
    final posts = LocalNotificationsController.instance;
    posts.postsList.value = [
      PostModel.fromJson(const {
        'id': 7,
        'title': 'تطبيق جديد',
        'body': 'تفاصيله هنا',
        'appName': 'azkary',
      }),
    ];
    await tester.pumpAndSettle();
    expect(posts.unreadCount, 1);
    await tester.scrollUntilVisible(find.text('إعلانات المكتبة'), 200,
        scrollable: find.byType(Scrollable).first);
    await tapText(tester, 'إعلانات المكتبة');
    expect(find.text('تفاصيله هنا'), findsNothing);
    await tapText(tester, 'تطبيق جديد');
    expect(find.text('تفاصيله هنا'), findsOneWidget);
    expect(posts.unreadCount, 0);
  });

  testWidgets('a wird reminds at the time the user picks', (tester) async {
    await openApp(tester, home: const RemindersScreen(), now: _morning);
    await tester.pumpAndSettle();
    // لا وقت واحد لأذكار ما بعد الصلاة / No single time fits these
    expect(find.text('أذكار بعد الصلاة'), findsNothing);
    await tester.tap(find.byType(SquareSwitch).first);
    await tester.pumpAndSettle();
    expect(notifications.scheduled.values.single, endsWith('@6:0'));

    await tapText(tester, 'أذكار الصباح');
    final wheel = tester
        .widget<ListWheelScrollView>(find.byType(ListWheelScrollView).first);
    (wheel.controller! as FixedExtentScrollController).jumpToItem(7);
    await tester.pumpAndSettle();
    await tapText(tester, 'تم');
    expect(notifications.scheduled.values.single, endsWith('@7:0'));
  });

  testWidgets('a free reminder is added and deleted', (tester) async {
    await openApp(tester, home: const RemindersScreen(), now: _morning);
    await tester.pumpAndSettle();
    await tapText(tester, 'تذكير جديد');
    await tester.enterText(find.byType(TextField), 'قراءة الكهف');
    await tapText(tester, 'احفظ التذكير');
    expect(notifications.scheduled.values.single, startsWith('قراءة الكهف@'));
    await tapText(tester, 'قراءة الكهف');
    await tapText(tester, 'احذف التذكير');
    expect(notifications.scheduled, isEmpty);
    expect(find.text('قراءة الكهف'), findsNothing);
  });

  testWidgets('the welcome shows once and turns on three reminders',
      (tester) async {
    await openApp(tester,
        home: const ShellScreen(),
        now: _morning,
        firstRun: true,
        before: () => Get.put<ShellController>(ShellController()));
    await tester.pumpAndSettle();
    expect(find.byType(WelcomeScreen), findsOneWidget);
    await tapText(tester, 'التالي');
    final before = AzkaryController.instance.fontSizeAzkar.value;
    await tester.tap(find.byTooltip('تكبير'));
    await tester.pumpAndSettle();
    expect(AzkaryController.instance.fontSizeAzkar.value, before + 2);
    await tapText(tester, 'التالي');
    // يغيّر وقت المساء قبل التفعيل / The evening time is changed first
    await tapText(tester, 'أذكار المساء');
    final wheel = tester
        .widget<ListWheelScrollView>(find.byType(ListWheelScrollView).first);
    (wheel.controller! as FixedExtentScrollController).jumpToItem(5);
    await tester.pumpAndSettle();
    await tapText(tester, 'تم');
    await tapText(tester, 'فعّل التذكيرات');
    expect(find.byType(WelcomeScreen), findsNothing);
    expect(notifications.scheduled.values.map((s) => s.split('@').last),
        ['6:0', '17:30', '21:30']);
  });

  for (final (name, size) in [
    ('small phone', const Size(320, 568)),
    ('phone', const Size(390, 844)),
    ('landscape', const Size(844, 390)),
    ('iPad', const Size(1024, 1366)),
  ]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets('new screens fit $name at ${scale}x', (tester) async {
        for (final lang in ['ar', 'es']) {
          Future<void> show(Widget home) async {
            await openApp(tester,
                home: home,
                size: size,
                textScale: scale,
                lang: lang,
                now: _morning,
                before: () => Get.put<ShellController>(ShellController()));
            await tester.pumpAndSettle();
          }

          /// يمر على الشاشة كلها فيُبنى كل ما فيها / Builds everything in it
          Future<void> scrollThrough() async {
            for (var i = 0; i < 12; i++) {
              final list = find.byType(Scrollable).hitTestable();
              if (list.evaluate().isEmpty) return;
              await tester.drag(list.first, const Offset(0, -300),
                  warnIfMissed: false);
              await tester.pumpAndSettle();
            }
          }

          for (final home in const [
            ShellScreen(),
            WirdScreen(),
            RemindersScreen(),
            SettingsScreen(),
            AboutScreen(),
            AnnouncementsScreen(),
          ]) {
            await show(home);
            await scrollThrough();
          }
          await show(const WelcomeScreen());
          for (var step = 0; step < 2; step++) {
            await tester.tap(find.byType(FilledButton));
            await tester.pumpAndSettle();
          }
          expect(find.byType(FilledButton).hitTestable(), findsOneWidget);

          await show(const WirdScreen());
          Get.toNamed<void>(AppRoutes.wirdBuilder);
          await tester.pumpAndSettle();
          await scrollThrough();
          expect(find.byType(FilledButton).hitTestable(), findsOneWidget);

          await show(const Scaffold());
          unawaited(
              pickTime(tester.element(find.byType(Scaffold)), TimeOfDay.now()));
          await tester.pumpAndSettle();
          await show(const Scaffold());
          unawaited(showFeedbackSheet(tester.element(find.byType(Scaffold))));
          await tester.pumpAndSettle();
          await scrollThrough();
        }
      });
    }
  }
}
