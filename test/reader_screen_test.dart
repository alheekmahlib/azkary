import 'dart:io';

import 'package:azkary/core/routes/app_pages.dart';
import 'package:azkary/core/routes/app_routes.dart';
import 'package:azkary/core/theme/app_theme.dart';
import 'package:azkary/core/translations/app_translations.dart';
import 'package:azkary/data/content/content_repository.dart';
import 'package:azkary/data/storage/favorites_repository.dart';
import 'package:azkary/data/storage/progress_repository.dart';
import 'package:azkary/data/storage/settings_repository.dart';
import 'package:azkary/features/favorites/favorites_controller.dart';
import 'package:azkary/features/library/library_controller.dart';
import 'package:azkary/features/library/library_screen.dart';
import 'package:azkary/features/settings/settings_screen.dart';
import 'package:azkary/presentation/controllers/appearance_controller.dart';
import 'package:azkary/presentation/controllers/azkary_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late ContentRepository content;

  setUpAll(() async {
    final dir = await Directory.systemTemp.createTemp('azkary_test');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (_) async => dir.path,
    );
    await GetStorage.init();
    await GetStorage.init(ProgressRepository.container);
    content = await ContentRepository.load();
    // الخطوط الحقيقية حتى تكون القياسات صادقة / Real fonts, honest layout
    for (final (family, file) in [
      ('Kufam', 'Kufam-VariableFont_wght.ttf'),
      ('naskh', 'NotoNaskhArabic-VariableFont_wght.ttf'),
      ('uthmanic2', 'UthmanicHafs_V20.ttf'),
    ]) {
      final bytes = File('assets/fonts/$file').readAsBytesSync();
      await (FontLoader(family)
            ..addFont(Future.value(ByteData.sublistView(bytes))))
          .load();
    }
  });

  Future<void> open(
    WidgetTester tester, {
    Widget home = const LibraryScreen(),
    Size size = const Size(390, 844),
    double textScale = 1,
    String lang = 'ar',
  }) async {
    // تُزال الشجرة السابقة قبل مسح مساراتها / Drop the old tree and its routes
    await tester.pumpWidget(const SizedBox());
    Get.reset();
    await tester.runAsync(() async {
      await GetStorage().erase();
      await GetStorage(ProgressRepository.container).erase();
      await GetStorage().write('lang', lang);
    });
    Get
      ..put(content)
      ..put(ProgressRepository())
      ..put(FavoritesController(Get.put(FavoritesRepository())))
      ..put(AppearanceController(Get.put(SettingsRepository())))
      ..put(AzkaryController())
      ..put(LibraryController(content));
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(GetMaterialApp(
      theme: AppTheme.of(AppearanceController.instance.period.value),
      locale: Locale(lang),
      supportedLocales: const [Locale('ar'), Locale('en'), Locale('es')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      translations: AppTranslations(),
      home: home,
      getPages: AppPages.pages,
    ));
    await tester.pump();
  }

  final countArea = find.byKey(const ValueKey('count-area'));

  Future<void> tapCount(WidgetTester tester) async {
    await tester.tap(countArea);
    await tester.pumpAndSettle(const Duration(milliseconds: 300));
  }

  testWidgets('counts, moves on, undoes and resumes', (tester) async {
    await open(tester);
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

  testWidgets('finishing shows completion, and reopening offers a reread',
      (tester) async {
    final single = content.categories.firstWhere((c) => c.adhkar.length == 1);
    await open(tester);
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
    await open(tester);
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
    await open(tester);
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
    await open(tester);
    await SettingsRepository().setReaderListMode(true);
    openReader('cat-001');
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('count-0')));
    await tester.pumpAndSettle();
    expect(Get.find<ProgressRepository>().counts('cat-001'), {'hisn-001': 1});
    expect(find.text('اكتمل'), findsOneWidget);
  });

  testWidgets('search opens the reader at the dhikr found', (tester) async {
    await open(tester);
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

  // أي تجاوز لحدود الشاشة يُفشل الاختبار / Any overflow fails these tests
  for (final (name, size) in [
    ('small phone', const Size(320, 568)),
    ('phone', const Size(390, 844)),
    ('landscape', const Size(844, 390)),
    ('iPad', const Size(1024, 1366)),
  ]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets('fits $name at ${scale}x', (tester) async {
        for (final lang in ['ar', 'es']) {
          await open(tester, size: size, textScale: scale, lang: lang);
          await tester.pumpAndSettle();
          for (final id in ['cat-001', 'quran-2']) {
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
            AppRoutes.quranDuas,
            AppRoutes.tib,
          ]) {
            Get.toNamed(route);
            await tester.pumpAndSettle();
            Get.back<void>();
            await tester.pumpAndSettle();
          }
          await open(tester,
              size: size,
              textScale: scale,
              lang: lang,
              home: const SettingsScreen());
          await tester.pumpAndSettle();
        }
      });
    }
  }
}
