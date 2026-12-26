import 'package:azkary/core/routes/app_routes.dart';
import 'package:azkary/data/content/content_repository.dart';
import 'package:azkary/data/storage/favorites_repository.dart';
import 'package:azkary/data/storage/progress_repository.dart';
import 'package:azkary/data/storage/settings_repository.dart';
import 'package:azkary/features/library/hisn_screen.dart';
import 'package:azkary/features/library/shelf_screen.dart';
import 'package:azkary/features/reader/reader_controller.dart';
import 'package:azkary/features/reader/reader_screen.dart';
import 'package:azkary/features/settings/settings_screen.dart';
import 'package:azkary/features/today/hijri_controller.dart';
import 'package:azkary/features/today/occasion_strip.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';

import 'screen_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(setUpScreens);

  final countArea = find.byKey(const ValueKey('count-area'));

  Future<void> tapCount(WidgetTester tester) async {
    await tester.tap(countArea);
    await tester.pumpAndSettle(const Duration(milliseconds: 300));
  }

  testWidgets('counts, moves on, undoes and resumes', (tester) async {
    await openApp(tester);
    openReader('cat-001');
    await tester.pumpAndSettle();
    expect(find.text('١ من ٢٤'), findsOneWidget);

    // المساحة كلها تعدّ حتى حافتها / The whole width counts, to its edge
    expect(tester.getSize(countArea).width, 390);
    await tapCount(tester);
    expect(find.text('٢ من ٢٤'), findsOneWidget);
    await tapCount(tester);
    expect(find.text('بقيت مرتان'), findsOneWidget);
    await tester.tap(find.text('تراجع'));
    await tester.pumpAndSettle();
    expect(find.text('المس للعدّ، ٣ مرات'), findsOneWidget);
    await tapCount(tester);

    await tester.tap(find.byTooltip('إغلاق'));
    await tester.pumpAndSettle();
    openReader('cat-001');
    await tester.pumpAndSettle();
    expect(find.text('٢ من ٢٤'), findsOneWidget);
    expect(find.text('بقيت مرتان'), findsOneWidget);
  });

  testWidgets('the dhikr is justified in every layout', (tester) async {
    for (final mode in ReaderMode.values) {
      await openApp(tester);
      await SettingsRepository().setReaderMode(mode);
      openReader('cat-001');
      await tester.pumpAndSettle();
      final text = tester.widget<Text>(find
          .descendant(of: find.byType(DhikrText), matching: find.byType(Text))
          .first);
      expect(text.textAlign, TextAlign.justify, reason: mode.name);
    }
  });

  testWidgets('finishing shows completion, and reopening offers a reread',
      (tester) async {
    final single = shipped.categories.firstWhere((c) => c.adhkar.length == 1);
    await openApp(tester);
    openReader(single.id);
    await tester.pumpAndSettle();
    for (var i = 0; i < single.adhkar.single.repeat; i++) {
      await tapCount(tester);
    }
    expect(find.text('أتممت ${single.title}'), findsOneWidget);
    expect(Get.find<ProgressRepository>().completed(), {single.id});

    await tester.tap(find.text('تراجع عن آخر عدّة'));
    await tester.pumpAndSettle();
    expect(Get.find<ProgressRepository>().completed(), isEmpty);
    await tapCount(tester);
    await tester.tap(find.text('تم'));
    await tester.pumpAndSettle();

    openReader(single.id);
    await tester.pumpAndSettle();
    await tester.tap(find.text('اقرأها مرة أخرى'));
    await tester.pumpAndSettle();
    expect(countArea, findsOneWidget);
    expect(Get.find<ProgressRepository>().completed(), {single.id});
  });

  testWidgets('swiping moves between adhkar without counting', (tester) async {
    await openApp(tester);
    openReader('cat-001');
    await tester.pumpAndSettle();
    // في العربية التالي إلى اليسار، فيُسحب إلى اليمين
    // In Arabic the next page is on the left, so the drag goes right
    await tester.fling(find.byType(PageView), const Offset(300, 0), 1000);
    await tester.pumpAndSettle();
    expect(find.text('٢ من ٢٤'), findsOneWidget);
    expect(Get.find<ProgressRepository>().counts('cat-001'), isEmpty);
  });

  testWidgets('one heart adds and removes; favourites show and restore it',
      (tester) async {
    await openApp(tester);
    openReader('cat-001');
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('أضف إلى المفضلة'));
    await tester.pump();
    expect(FavoritesRepository().read().single.key, 'hisn-001');
    expect(find.byTooltip('أزل من المفضلة'), findsOneWidget);
    await tester.tap(find.byTooltip('إغلاق'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('المفضلة'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('أزل من المفضلة'));
    await tester.pumpAndSettle();
    expect(find.text('لم تضف ذكراً إلى المفضلة بعد'), findsOneWidget);
    await tester.tap(find.text('تراجع'));
    await tester.pumpAndSettle();
    expect(FavoritesRepository().read().single.categoryId, 'cat-001');
  });

  testWidgets('list mode counts in place', (tester) async {
    await openApp(tester);
    await SettingsRepository().setReaderMode(ReaderMode.list);
    openReader('cat-001');
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('count-0')));
    await tester.pumpAndSettle();
    expect(Get.find<ProgressRepository>().counts('cat-001'), {'hisn-001': 1});
    expect(find.text('اكتمل'), findsOneWidget);
  });

  group('card stack', () {
    Finder card(int i) => find.byKey(ValueKey('card-$i'));

    Future<void> openStack(WidgetTester tester) async {
      await openApp(tester);
      await SettingsRepository().setReaderMode(ReaderMode.stack);
      openReader('cat-001');
      await tester.pumpAndSettle();
    }

    testWidgets('a finished card lifts off the one behind', (tester) async {
      await openStack(tester);
      expect(card(0), findsOneWidget);
      expect(card(1), findsNothing);
      await tester.tapAt(tester.getCenter(card(0)));
      await tester.pump();
      // مهلة رؤية الاكتمال ثم بداية الحركة / The pause, then the lift begins
      await tester.pump(ReaderController.advanceDelay);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 160));
      expect(card(1), findsOneWidget);
      expect(tester.getTopLeft(card(0)).dy,
          lessThan(tester.getTopLeft(card(1)).dy));
      await tester.pumpAndSettle();
      expect(card(0), findsNothing);
      expect(find.text('٢ من ٢٤'), findsOneWidget);
      expect(Get.find<ProgressRepository>().counts('cat-001'), {'hisn-001': 1});

      // المتكرر يبقى حتى يكتمل / A repeated dhikr stays until complete
      await tester.tap(card(1));
      await tester.pumpAndSettle(const Duration(milliseconds: 300));
      expect(find.text('بقيت مرتان'), findsOneWidget);

      await tester.tap(find.byTooltip('تراجع'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('تراجع'));
      await tester.pumpAndSettle();
      expect(card(0), findsOneWidget);
      expect(card(1), findsNothing);
      expect(Get.find<ProgressRepository>().counts('cat-001'), isEmpty);
    });

    testWidgets('dragging sideways moves without counting', (tester) async {
      await openStack(tester);
      // أول بطاقة لا شيء قبلها / Nothing comes before the first card
      await tester.fling(card(0), const Offset(-300, 0), 1000);
      await tester.pumpAndSettle();
      expect(card(0), findsOneWidget);
      await tester.fling(card(0), const Offset(300, 0), 1000);
      await tester.pumpAndSettle();
      expect(card(1), findsOneWidget);
      // سحب قصير يعود / A short drag springs back
      await tester.drag(card(1), const Offset(40, 0));
      await tester.pumpAndSettle();
      expect(card(1), findsOneWidget);
      await tester.fling(card(1), const Offset(-300, 0), 1000);
      await tester.pumpAndSettle();
      expect(card(0), findsOneWidget);
      expect(Get.find<ProgressRepository>().counts('cat-001'), isEmpty);
    });

    testWidgets('the last card leads to completion', (tester) async {
      final single = shipped.categories
          .firstWhere((c) => c.adhkar.length == 1 && c.adhkar.first.repeat < 4);
      await openApp(tester);
      await SettingsRepository().setReaderMode(ReaderMode.stack);
      openReader(single.id);
      await tester.pumpAndSettle();
      for (var i = 0; i < single.adhkar.single.repeat; i++) {
        await tester.tap(card(0));
        await tester.pumpAndSettle(const Duration(milliseconds: 300));
      }
      expect(find.text('أتممت ${single.title}'), findsOneWidget);
    });

    testWidgets('is chosen beside the other two and remembered',
        (tester) async {
      await openApp(tester);
      openReader('cat-001');
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('حجم الخط وطريقة العرض'));
      await tester.pumpAndSettle();
      expect(find.text('ذكر في الصفحة'), findsOneWidget);
      expect(find.text('قائمة'), findsOneWidget);
      await tester.tap(find.text('بطاقات مكدّسة'));
      await tester.pumpAndSettle();
      expect(card(0), findsOneWidget);
      expect(SettingsRepository().readerMode, ReaderMode.stack);
    });

    for (final (size, scale) in [
      (const Size(320, 568), 1.0),
      (const Size(320, 568), 2.0),
      (const Size(390, 844), 2.0),
      (const Size(844, 390), 1.0),
      (const Size(844, 390), 2.0),
      (const Size(1024, 1366), 1.0),
    ]) {
      testWidgets('fits $size at ${scale}x', (tester) async {
        for (final lang in ['ar', 'es']) {
          await openApp(tester, size: size, textScale: scale, lang: lang);
          await SettingsRepository().setReaderMode(ReaderMode.stack);
          openReader('cat-001');
          await tester.pumpAndSettle();
          expect(card(0).hitTestable(), findsOneWidget);
          await tester.tap(find.byIcon(Icons.text_fields));
          await tester.pumpAndSettle();
        }
      });
    }
  });

  test('the old list choice is kept', () async {
    await GetStorage().erase();
    expect(SettingsRepository().readerMode, ReaderMode.pages);
    await GetStorage().write('reader_list_mode', true);
    expect(SettingsRepository().readerMode, ReaderMode.list);
  });

  testWidgets('search opens the reader at the dhikr found', (tester) async {
    await openApp(tester);
    await tester.enterText(find.byType(TextField), 'التسبيح');
    await tester.pumpAndSettle();
    expect(find.textContaining(RegExp('نتيجة|نتيجتان|نتائج')), findsWidgets);
    await tester.enterText(find.byType(TextField), 'قهوة');
    await tester.pumpAndSettle();
    expect(find.text('لا نتائج لكلمة «قهوة»'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'اجير من الجن');
    await tester.pumpAndSettle();
    await tester.tap(find.text('أذكار الصباح'));
    await tester.pumpAndSettle();
    expect(countArea, findsOneWidget);
    expect(find.text('١ من ٢٤'), findsOneWidget);
  });

  testWidgets('the Hisn card opens its categories', (tester) async {
    await openApp(tester);
    final group = shipped.groups.first.title;
    // الأبواب في شاشتها، لا في تبويب الأذكار / Only on their own screen
    expect(find.text(group), findsNothing);
    expect(find.text('١٣٣ باباً'), findsOneWidget);
    await tester.tap(find.text('حصن المسلم'));
    await tester.pumpAndSettle();
    expect(find.byType(HisnScreen), findsOneWidget);
    for (final g in shipped.groups) {
      await tester.scrollUntilVisible(find.text(g.title), 200,
          scrollable: find.byType(Scrollable).last);
    }
    await tester.scrollUntilVisible(find.text(group), -200,
        scrollable: find.byType(Scrollable).last);
    await tester.tap(find.text(group));
    await tester.pumpAndSettle();
    final first = shipped.categories
        .firstWhere((c) => c.groupId == shipped.groups.first.id);
    await tester.tap(find.text(first.title));
    await tester.pumpAndSettle();
    expect(countArea, findsOneWidget);
  });

  // أي تجاوز لحدود الشاشة يُفشل الاختبار / Any overflow fails these tests
  testWidgets('unapproved shelves are hidden, approved ones open',
      (tester) async {
    // محتوى لم يُعتمد منه قسم / Content with no shelf approved
    final none = ContentRepository(
      groups: shipped.groups,
      categories: shipped.categories,
      surahs: shipped.surahs,
      tib: shipped.tib,
      adhkar: [for (final c in shipped.categories) ...c.adhkar],
    );
    await openApp(tester, content: none);
    expect(find.text('الرقية الشرعية'), findsNothing);

    await openApp(tester, content: trial);
    await tester.tap(find.text('الرقية الشرعية'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('الرُّقية الشرعية من السنة النبوية'));
    await tester.pumpAndSettle();
    expect(find.text('١ من ٢٥'), findsOneWidget);
  });

  testWidgets('the Hijri date is adjusted within two days', (tester) async {
    await openApp(tester,
        home: const SettingsScreen(), now: DateTime(2026, 5, 26));
    await tester.scrollUntilVisible(find.text('تعديل التاريخ الهجري'), 200,
        scrollable: find.byType(Scrollable).first);
    await tester.ensureVisible(find.text('تعديل التاريخ الهجري'));
    await tester.pump();
    await tester.tap(find.text('تعديل التاريخ الهجري'));
    await tester.pumpAndSettle();
    final later = find.byTooltip('زيادة يوم');
    final hijri = HijriController.instance;
    final before = hijri.date.hDay;
    for (var i = 0; i < 3; i++) {
      await tester.tap(later);
      await tester.pump();
    }
    expect(hijri.adjustment.value, 2);
    expect(hijri.date.hDay, before + 2);
    expect(find.text('زيادة يومين'), findsNWidgets(2));
    expect(SettingsRepository().hijriAdjustment, 2);
  });

  testWidgets('an occasion opens its category', (tester) async {
    // الجمعة / Friday
    await openApp(tester,
        home: const Scaffold(body: OccasionStrip()),
        now: DateTime(2026, 12, 25));
    await tester.tap(find.textContaining('فضل الصلاة على النبي'));
    await tester.pumpAndSettle();
    expect(find.text('١ من ٥'), findsOneWidget);
  });

  for (final (name, size) in [
    ('small phone', const Size(320, 568)),
    ('phone', const Size(390, 844)),
    ('landscape', const Size(844, 390)),
    ('iPad', const Size(1024, 1366)),
  ]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets('fits $name at ${scale}x', (tester) async {
        for (final lang in ['ar', 'es']) {
          await openApp(tester,
              size: size, textScale: scale, lang: lang, content: trial);
          await tester.pumpAndSettle();
          for (final id in ['cat-001', 'quran-2', 'dua-khatm']) {
            openReader(id);
            await tester.pumpAndSettle();
            expect(countArea.hitTestable(), findsOneWidget);
            await tester.tap(find.byType(IconButton).at(1));
            await tester.pumpAndSettle();
            Get
              ..back<void>()
              ..back<void>();
            await tester.pumpAndSettle();
          }
          for (final route in [
            AppRoutes.favorites,
            AppRoutes.hisn,
            AppRoutes.quranDuas,
            AppRoutes.tib,
          ]) {
            Get.toNamed(route);
            await tester.pumpAndSettle();
            Get.back<void>();
            await tester.pumpAndSettle();
          }
          await openApp(tester,
              size: size,
              textScale: scale,
              lang: lang,
              home: const SettingsScreen());
          await tester.pumpAndSettle();
          // عرفة والجمعة معاً أطول ما يظهر / Arafah on a Friday is the tallest
          await openApp(tester,
              size: size,
              textScale: scale,
              lang: lang,
              content: trial,
              now: DateTime(2020, 7, 31),
              home: const Scaffold(
                  body: SingleChildScrollView(child: OccasionStrip())));
          await tester.pumpAndSettle();
          await openApp(tester,
              size: size, textScale: scale, lang: lang, content: trial);
          Get.toNamed(AppRoutes.shelf, parameters: {'id': 'duas'});
          await tester.pumpAndSettle();
          expect(find.byType(ShelfScreen), findsOneWidget);
        }
      });
    }
  }
}
