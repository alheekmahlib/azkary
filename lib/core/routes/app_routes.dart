import 'package:get/get.dart';

/// أسماء المسارات المُسمّاة / Named route paths
class AppRoutes {
  static const home = '/home';
  static const reader = '/reader';
  static const favorites = '/favorites';
  static const quranDuas = '/quran-duas';
  static const shelf = '/shelf';
  static const tib = '/tib';
  static const tibChapter = '/tib-chapter';
  static const announcements = '/announcements';
  static const reminders = '/reminders';
  static const prayerTimes = '/prayer-times';
  static const place = '/place';
  static const wirdBuilder = '/wird-builder';
  static const welcome = '/welcome';
  static const about = '/about';
  static const ourApps = '/ourApps';
  static const feedback = '/feedback';
}

/// يفتح باباً أو سورة أو المفضلة، وقد يبدأ من ذكر بعينه
/// Opens a category, a surah or the favourites, perhaps at one dhikr
Future<void>? openReader(String collectionId, {String? startId}) =>
    Get.toNamed(AppRoutes.reader, parameters: {
      'id': collectionId,
      if (startId != null) 'start': startId,
    });
