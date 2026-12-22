import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';

import '../../core/theme/app_theme.dart';

/// اللغة وحجم نص الذكر / Language and dhikr text size
class AzkaryController extends GetxController {
  static AzkaryController get instance => Get.isRegistered<AzkaryController>()
      ? Get.find<AzkaryController>()
      : Get.put(AzkaryController());

  static const String _langKey = 'lang';
  static const String _sizeKey = 'font_azkar_size';

  final GetStorage _box = GetStorage();

  final Rxn<Locale> initialLang = Rxn<Locale>();
  final RxDouble fontSizeAzkar = ReadingFonts.defaultSize.obs;

  @override
  void onInit() {
    super.onInit();
    final code = _box.read<String>(_langKey);
    initialLang.value = code == null ? const Locale('ar', 'AE') : Locale(code);
    Get.locale = initialLang.value;
    fontSizeAzkar.value = (_box.read<num>(_sizeKey) ?? ReadingFonts.defaultSize)
        .toDouble()
        .clamp(ReadingFonts.minSize, ReadingFonts.maxSize);
  }

  Future<void> saveAzkarFontSize(double size) {
    fontSizeAzkar.value = size;
    return _box.write(_sizeKey, size);
  }

  void changeLocale(String code) {
    final locale = Locale(code);
    initialLang.value = locale;
    Get.updateLocale(locale);
    _box.write(_langKey, code);
  }
}
