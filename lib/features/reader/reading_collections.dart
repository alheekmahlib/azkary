import '../../data/content/content_repository.dart';
import '../../data/models/content_models.dart';
import '../../data/storage/favorites_repository.dart';
import 'reading_session.dart';

/// يبني ما يُقرأ من معرّفه، فيصلح للروابط والإشعارات
/// Builds a readable collection from its id, usable by links and notifications
class ReadingCollections {
  const ReadingCollections(this._content, this._favorites);

  static const String favoritesId = 'favorites';

  final ContentRepository _content;
  final FavoritesRepository _favorites;

  static String surahId(int number) => 'quran-$number';

  /// العنوان فارغ للمفضلة وتسميه الواجهة / Favourites are titled by the UI
  ReadingCollection? find(String id) {
    if (id == favoritesId) {
      return ReadingCollection(id: id, title: '', items: favorites());
    }
    if (_content.category(id) case final category?) {
      return ReadingCollection(
        id: id,
        title: category.title,
        items: [for (final d in category.adhkar) _dhikr(d, category)],
      );
    }
    final surah = id.startsWith('quran-')
        ? _content.surah(int.tryParse(id.substring('quran-'.length)))
        : null;
    if (surah == null) return null;
    return ReadingCollection(
      id: id,
      title: 'سورة ${surah.name}',
      items: [for (final d in surah.duas) _quranDua(d, surah)],
    );
  }

  List<ReadingItem> favorites() => [
        for (final favorite in _favorites.read())
          if (_resolve(favorite) case final item?) item,
      ];

  ReadingItem? _resolve(Favorite favorite) {
    if (favorite.legacy case final legacy?)
      return _legacy(favorite.key, legacy);
    final category = _content.category(favorite.categoryId);
    final dhikr =
        category?.adhkar.where((d) => d.id == favorite.key).firstOrNull ??
            _content.dhikr(favorite.key);
    if (dhikr != null) return _dhikr(dhikr, category);
    for (final surah in _content.surahs) {
      for (final dua in surah.duas) {
        if (dua.id == favorite.key) return _quranDua(dua, surah);
      }
    }
    return null;
  }

  ReadingItem _dhikr(Dhikr d, DhikrCategory? category) => ReadingItem(
        id: d.id,
        text: d.text,
        repeat: d.repeat,
        virtue: d.virtue,
        source: d.source,
        origin: category?.title,
        categoryId: category?.id,
      );

  ReadingItem _quranDua(QuranDua d, SurahDuas surah) => ReadingItem(
        id: d.id,
        text: d.text,
        quranFont: true,
        source: 'سورة ${surah.name}، ${d.ayahs}',
        origin: 'سورة ${surah.name}',
      );

  /// مفضلة قديمة لا مقابل لها في المحتوى / An old favourite with no match
  ReadingItem _legacy(String key, Map<String, dynamic> map) {
    String? text(String field) {
      final value = (map[field] as String? ?? '').trim();
      return value.isEmpty ? null : value;
    }

    final repeat = int.tryParse(text('count') ?? '') ?? 1;
    return ReadingItem(
      id: key,
      text: text('zekr') ?? '',
      repeat: repeat > 0 ? repeat : 1,
      virtue: text('description'),
      source: text('reference'),
      origin: text('category'),
    );
  }
}
