part of '../azkar.dart';

class AzkarByCategory {
  final List<Azkar> _azkarList = [];

  void getAzkarByCategory(String title) {
    final category = Get.find<ContentRepository>().categoryByTitle(title);
    _azkarList.addAll([
      for (final dhikr in category?.adhkar ?? const <Dhikr>[])
        Azkar.fromDhikr(dhikr, category),
    ]);
  }

  List<Azkar> get azkarList => _azkarList;
}
