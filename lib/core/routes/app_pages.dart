import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../features/favorites/favorites_screen.dart';
import '../../features/library/quran_duas_screen.dart';
import '../../features/reader/reader_screen.dart';
import '../../features/shell/shell_controller.dart';
import '../../features/shell/shell_screen.dart';
import '../../features/tib/tib_screens.dart';
import '../../presentation/screens/about/about.dart';
import '../../presentation/screens/feedback/feedback.dart';
import '../../presentation/screens/local_notification/local_notification.dart';
import '../../presentation/screens/our_apps/our_apps.dart';
import '../theme/legacy_theme.dart';
import 'app_routes.dart';

/// قائمة صفحات GetX مع روابطها (Bindings)
/// GetX pages list with their Bindings
class AppPages {
  static final List<GetPage> pages = [
    GetPage(
      name: AppRoutes.home,
      page: () => const ShellScreen(),
      binding: ShellBinding(),
    ),
    GetPage(
      name: AppRoutes.reader,
      page: () => const ReaderScreen(),
      binding: ReaderBinding(),
    ),
    GetPage(
      name: AppRoutes.favorites,
      page: () => const FavoritesScreen(),
    ),
    GetPage(
      name: AppRoutes.quranDuas,
      page: () => const QuranDuasScreen(),
    ),
    GetPage(name: AppRoutes.tib, page: () => const TibScreen()),
    GetPage(name: AppRoutes.tibChapter, page: () => const TibChapterScreen()),
    // شاشات لم يُعد تصميمها بعد / Screens not redesigned yet
    GetPage(
      name: AppRoutes.notifications,
      page: () => Scaffold(
        appBar: AppBar(),
        body: LegacyTheme(child: NotificationsScreen()),
      ),
    ),
    GetPage(
      name: AppRoutes.about,
      page: () => LegacyTheme(child: AboutApp()),
      binding: AboutBinding(),
    ),
    GetPage(
      name: AppRoutes.ourApps,
      page: () => const LegacyTheme(child: OurApps()),
      binding: OurAppsBinding(),
    ),
    GetPage(
      name: AppRoutes.feedback,
      page: () => const LegacyTheme(child: FeedbackThreadScreen()),
      binding: FeedbackBinding(),
    ),
  ];
}
