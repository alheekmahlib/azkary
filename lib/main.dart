import 'dart:developer';
import 'dart:io';

import 'package:desktop_window/desktop_window.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';

import '/myApp.dart';
import 'core/services/notifications_helper.dart' as notify;
import 'data/content/content_repository.dart';
import 'data/migration/favorites_migration.dart';
import 'data/storage/favorites_repository.dart';
import 'data/storage/prayer_repository.dart';
import 'data/storage/progress_repository.dart';
import 'data/storage/settings_repository.dart';
import 'data/storage/wird_repository.dart';
import 'features/about/rating_prompt.dart';
import 'features/favorites/favorites_controller.dart';
import 'features/home_widgets/widget_sync.dart';
import 'features/prayers/prayer_controller.dart';
import 'features/settings/settings_controller.dart';
import 'features/today/hijri_controller.dart';
import 'features/wird/wird_controller.dart';
import 'presentation/controllers/appearance_controller.dart';
import 'presentation/controllers/azkary_controller.dart';
import 'presentation/controllers/reminder_controller.dart';

// دالة التشغيل الرئيسية / Main function
void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // تعيين حجم النافذة للأنظمة المكتبية / Set window size for desktop platforms
  if (Platform.isMacOS || Platform.isWindows || Platform.isLinux) {
    windowSize();
  }

  // تهيئة GetStorage (طبقة التخزين الموحّدة) / Initialize GetStorage (unified storage)
  await GetStorage.init();
  await GetStorage.init(ProgressRepository.container);

  // تهيئة الإشعارات / Initialize notifications
  // لا يمنع فشلها فتح التطبيق / A failure here must not block launch
  try {
    await init();
  } catch (e) {
    log('Notifications init failed: $e', name: 'main');
  }

  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);

  // تحميل المحتوى ثم ترحيل بيانات الإصدارات السابقة
  // Load the content, then migrate data from earlier releases
  final content = Get.put(await ContentRepository.load());
  final favorites = Get.put(FavoritesRepository());
  try {
    await FavoritesMigration(content, favorites).run();
  } catch (e) {
    // المفضلة القديمة باقية، ويُعاد الترحيل في التشغيل التالي
    // Old favorites are intact; the migration runs again on next launch
    log('Favorites migration failed: $e', name: 'main');
  }

  // تسجيل المتحكمات العامة (تُستخدم قبل أي مسار وأثناء دورة حياة التطبيق)
  // Register global controllers (used before any route and across app lifecycle)
  Get.put(AzkaryController());
  Get.put(FavoritesController(favorites));
  final progress = Get.put(ProgressRepository());
  final settings = Get.put(SettingsRepository());
  // المواقيت أولاً، فمنها حدود اليوم وألوانه والتذكيرات
  // Prayer times first: the day's bounds, colours and reminders follow them
  final prayers = Get.put(
      PrayerController(repository: PrayerRepository(), settings: settings));
  Get.put(ReminderController(prayers: prayers));
  Get.put(AppearanceController(settings));
  Get.put(HijriController(settings));
  Get.put(SettingsController(settings));
  Get.put(WirdController(
    content: content,
    favorites: favorites,
    progress: progress,
    repository: Get.put(WirdRepository()),
  ));
  if (WidgetSync.isSupported) {
    Get.put(WidgetSync(content: content, progress: progress));
  }

  // رخصة بيانات المدن تلزم ذكر مصدرها / The city data's licence asks for credit
  LicenseRegistry.addLicense(
      () => Stream.value(const LicenseEntryWithLineBreaks(
            ['GeoNames'],
            'City names and coordinates: GeoNames (https://www.geonames.org), '
            'licensed under CC BY 4.0 '
            '(https://creativecommons.org/licenses/by/4.0/). '
            'The list was shortened and reformatted.',
          )));

  runApp(const MyApp());

  // طلب التقييم بعد بناء الإطار الأول / Ask for a rating after the first frame
  WidgetsBinding.instance
      .addPostFrameCallback((_) => RatingPrompt.showWhenDue());
}

// تعيين حجم النافذة / Set window size
Future<void> windowSize() async {
  await DesktopWindow.setMinWindowSize(const Size(860, 640));
}

// تهيئة الإشعارات / Initialize notifications
Future<void> init() async {
  // تهيئة Awesome Notifications / Initialize Awesome Notifications
  await notify.NotifyHelper.initAwesomeNotifications();

  // الإذن يُطلب عند تفعيل أول تذكير، لا عند الإقلاع
  // Permission is requested when the first reminder is enabled, not at launch
  await notify.NotifyHelper().setNotificationsListeners();
}
