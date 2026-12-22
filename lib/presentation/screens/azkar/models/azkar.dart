part of '../azkar.dart';

/// صف العرض في الشاشات الحالية / Row shown by the current screens
class Azkar {
  const Azkar({
    required this.id,
    required this.category,
    required this.zekr,
    this.categoryId,
    this.count = '1',
    this.description = '',
    this.reference = '',
  });

  Azkar.fromDhikr(Dhikr dhikr, DhikrCategory? category)
      : id = dhikr.id,
        category = category?.title ?? '',
        categoryId = category?.id,
        count = '${dhikr.repeat}',
        description = dhikr.virtue ?? '',
        reference = dhikr.source ?? '',
        zekr = dhikr.text;

  Azkar.fromQuranDua(QuranDua dua, SurahDuas surah)
      : id = dua.id,
        category = surah.name,
        categoryId = null,
        count = '1',
        description = '',
        reference = dua.ayahs,
        zekr = dua.text;

  /// مفضلة قديمة بقيت بنصها / An old favourite kept with its own text
  Azkar.fromLegacy(this.id, Map<String, dynamic> map)
      : category = map['category'] as String? ?? '',
        categoryId = null,
        count = map['count'] as String? ?? '',
        description = map['description'] as String? ?? '',
        reference = map['reference'] as String? ?? '',
        zekr = map['zekr'] as String? ?? '';

  final String id;
  final String category;
  final String? categoryId;
  final String count;
  final String description;
  final String reference;
  final String zekr;
}
