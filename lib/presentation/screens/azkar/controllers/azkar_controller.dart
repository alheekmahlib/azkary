part of '../azkar.dart';

/// AzkarController - تحكم في الأذكار المفضلة
/// Controller for managing favorite Azkar
class AzkarController extends GetxController {
  // قائمة الأذكار - List of Azkar
  final RxList<Azkar> azkarList = <Azkar>[].obs;

  // حالة التحميل - Loading state
  final RxBool isLoading = false.obs;

  // رسالة الخطأ - Error message
  final RxString errorMessage = ''.obs;

  FavoritesRepository get _favorites => Get.find<FavoritesRepository>();

  ContentRepository get _content => Get.find<ContentRepository>();

  /// الحصول على الكنترولر - Get controller instance
  static AzkarController get instance => Get.isRegistered<AzkarController>()
      ? Get.find<AzkarController>()
      : Get.put(AzkarController());

  @override
  void onInit() {
    super.onInit();
    getAzkar();
  }

  /// إضافة ذكر إلى المفضلة، ولا يتكرر الذكر نفسه
  /// Add a dhikr to favorites; the same dhikr is never added twice
  Future<void> addAzkar(Azkar azkar) async {
    await _favorites.add(Favorite(azkar.id, categoryId: azkar.categoryId));
    getAzkar();
  }

  /// قراءة المفضلة / Read favorites
  void getAzkar() {
    try {
      errorMessage.value = '';
      azkarList.value = [
        for (final favorite in _favorites.read())
          if (_resolve(favorite) case final azkar?) azkar,
      ];
    } catch (e) {
      log('Error getting azkar: $e', name: 'AzkarController');
      errorMessage.value = 'خطأ في جلب الأذكار: $e';
    }
  }

  /// حذف ذكر من المفضلة - Delete azkar from favorites
  Future<void> deleteAzkar(Azkar azkar, BuildContext context) async {
    azkarList.removeWhere((a) => a.id == azkar.id);
    await _favorites.remove(azkar.id);
    if (context.mounted) customSnackBar(context, 'deletedZekrBookmark'.tr);
  }

  Azkar? _resolve(Favorite favorite) {
    if (favorite.legacy case final legacy?) {
      return Azkar.fromLegacy(favorite.key, legacy);
    }
    final category = _content.category(favorite.categoryId);
    final dhikr =
        category?.adhkar.where((d) => d.id == favorite.key).firstOrNull ??
            _content.dhikr(favorite.key);
    if (dhikr != null) return Azkar.fromDhikr(dhikr, category);
    for (final surah in _content.surahs) {
      for (final dua in surah.duas) {
        if (dua.id == favorite.key) return Azkar.fromQuranDua(dua, surah);
      }
    }
    log('Unknown favorite ${favorite.key}', name: 'AzkarController');
    return null;
  }
}
