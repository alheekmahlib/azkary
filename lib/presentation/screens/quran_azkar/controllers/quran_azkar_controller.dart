part of '../quran_azkar.dart';

/// QuranAzkarController - تحكم في أذكار القرآن
/// Controller for managing Quran Azkar data
class QuranAzkarController extends GetxController {
  /// الحصول على الكنترولر - Get controller instance
  static QuranAzkarController get instance =>
      Get.isRegistered<QuranAzkarController>()
          ? Get.find<QuranAzkarController>()
          : Get.put(QuranAzkarController());

  // قائمة السور - List of Surahs
  List<SurahDuas> get surahs => Get.find<ContentRepository>().surahs;
}
