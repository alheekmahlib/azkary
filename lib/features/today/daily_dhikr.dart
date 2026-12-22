import '../../data/content/content_repository.dart';
import '../../data/models/content_models.dart';
import '../reader/reading_collections.dart';

/// دعاء قرآني واحد لليوم كله، لا يتبدل مع كل فتح
/// One Quranic dua for the whole day, not a new one at every launch
class DailyDhikr {
  const DailyDhikr(this.surah, this.dua);

  /// القصير وحده حتى يُقرأ في لمحة / Short ones only, to read at a glance
  static const int _maxLength = 170;

  final SurahDuas surah;
  final QuranDua dua;

  String get collectionId => ReadingCollections.surahId(surah.number);

  static DailyDhikr? of(ContentRepository content, DateTime day) {
    final all = [
      for (final surah in content.surahs)
        for (final dua in surah.duas)
          if (dua.text.length <= _maxLength) DailyDhikr(surah, dua),
    ];
    if (all.isEmpty) return null;
    // بالتوقيت العالمي حتى لا يغيّر التوقيت الصيفي العدد
    // In UTC so daylight saving cannot change the count
    final number = DateTime.utc(day.year, day.month, day.day)
        .difference(DateTime.utc(2026))
        .inDays;
    return all[number % all.length];
  }
}
