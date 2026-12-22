import 'package:get/get.dart';

import '../../features/about/about_screen.dart';
import '../../features/favorites/favorites_screen.dart';
import '../../features/library/quran_duas_screen.dart';
import '../../features/library/shelf_screen.dart';
import '../../features/prayers/place_screen.dart';
import '../../features/prayers/prayer_times_screen.dart';
import '../../features/reader/reader_screen.dart';
import '../../features/reminders/reminders_screen.dart';
import '../../features/shell/shell_controller.dart';
import '../../features/shell/shell_screen.dart';
import '../../features/tib/tib_screens.dart';
import '../../features/welcome/welcome_screen.dart';
import '../../features/wird/wird_builder_controller.dart';
import '../../features/wird/wird_builder_screen.dart';
import '../../presentation/screens/feedback/feedback.dart';
import '../../presentation/screens/local_notification/local_notification.dart';
import '../../presentation/screens/our_apps/our_apps.dart';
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
    GetPage(name: AppRoutes.shelf, page: () => const ShelfScreen()),
    GetPage(name: AppRoutes.tib, page: () => const TibScreen()),
    GetPage(name: AppRoutes.tibChapter, page: () => const TibChapterScreen()),
    GetPage(name: AppRoutes.reminders, page: () => const RemindersScreen()),
    GetPage(
      name: AppRoutes.prayerTimes,
      page: () => const PrayerTimesScreen(),
    ),
    GetPage(name: AppRoutes.place, page: () => const PlaceScreen()),
    GetPage(
      name: AppRoutes.wirdBuilder,
      page: () => const WirdBuilderScreen(),
      binding: WirdBuilderBinding(),
    ),
    GetPage(name: AppRoutes.welcome, page: () => const WelcomeScreen()),
    GetPage(
      name: AppRoutes.announcements,
      page: () => const AnnouncementsScreen(),
    ),
    GetPage(name: AppRoutes.about, page: () => const AboutScreen()),
    GetPage(
      name: AppRoutes.ourApps,
      page: () => const OurApps(),
      binding: OurAppsBinding(),
    ),
    GetPage(
      name: AppRoutes.feedback,
      page: () => const FeedbackThreadScreen(),
      binding: FeedbackBinding(),
    ),
  ];
}
