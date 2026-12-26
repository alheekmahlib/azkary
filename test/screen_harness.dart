import 'dart:io';

import 'package:azkary/core/routes/app_pages.dart';
import 'package:azkary/core/theme/app_theme.dart';
import 'package:azkary/core/translations/app_translations.dart';
import 'package:azkary/data/content/content_repository.dart';
import 'package:azkary/data/storage/favorites_repository.dart';
import 'package:azkary/data/storage/progress_repository.dart';
import 'package:azkary/data/storage/settings_repository.dart';
import 'package:azkary/data/storage/wird_repository.dart';
import 'package:azkary/features/favorites/favorites_controller.dart';
import 'package:azkary/features/library/library_controller.dart';
import 'package:azkary/features/library/library_screen.dart';
import 'package:azkary/features/settings/settings_controller.dart';
import 'package:azkary/features/today/hijri_controller.dart';
import 'package:azkary/features/wird/wird_controller.dart';
import 'package:azkary/presentation/controllers/appearance_controller.dart';
import 'package:azkary/presentation/controllers/azkary_controller.dart';
import 'package:azkary/presentation/controllers/reminder_controller.dart';
import 'package:azkary/presentation/screens/local_notification/local_notification.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';

import 'fake_notifications.dart';
import 'trial_content.dart';

/// لا يتصل الاختبار بالشبكة / Tests never touch the network
class _OfflineAnnouncements extends LocalNotificationsController {
  @override
  Future<void> fetchNewNotifications() async {}
}

late ContentRepository shipped;
late ContentRepository trial;
late FakeNotifications notifications;

/// تهيئة مشتركة لاختبارات الشاشات / Shared set-up of the screen tests
Future<void> setUpScreens() async {
  final dir = await Directory.systemTemp.createTemp('azkary_test');
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(
    const MethodChannel('plugins.flutter.io/path_provider'),
    (_) async => dir.path,
  );
  await GetStorage.init();
  await GetStorage.init(ProgressRepository.container);
  shipped = await ContentRepository.load();
  trial = await loadTrialContent();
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
}

Future<void> openApp(
  WidgetTester tester, {
  Widget home = const LibraryScreen(),
  Size size = const Size(390, 844),
  double textScale = 1,
  String lang = 'ar',
  ContentRepository? content,
  DateTime? now,
  bool firstRun = false,
  void Function()? before,
}) async {
  // تُزال الشجرة السابقة قبل مسح مساراتها / Drop the old tree and its routes
  await tester.pumpWidget(const SizedBox());
  Get.reset();
  await tester.runAsync(() async {
    await GetStorage().erase();
    await GetStorage(ProgressRepository.container).erase();
    await GetStorage().write('lang', lang);
    // الترحيب له اختباره / The welcome has its own test
    if (!firstRun) await GetStorage().write('is_first_time', false);
  });
  final clock = now == null ? null : () => now;
  final library = content ?? shipped;
  final progress = ProgressRepository(now: clock);
  final favorites = FavoritesRepository();
  notifications = FakeNotifications();
  final settings = SettingsRepository();
  Get
    ..put(library)
    ..put(progress)
    ..put(favorites)
    ..put(FavoritesController(favorites))
    ..put(settings)
    ..put(AppearanceController(settings, now: clock))
    ..put(HijriController(settings, now: clock))
    ..put(AzkaryController())
    ..put(LibraryController(library))
    ..put(ReminderController(notifications: notifications))
    ..put<LocalNotificationsController>(_OfflineAnnouncements())
    ..put(SettingsController(settings))
    ..put(WirdController(
      content: library,
      favorites: favorites,
      progress: progress,
      repository: Get.put(WirdRepository()),
    ));
  before?.call();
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
