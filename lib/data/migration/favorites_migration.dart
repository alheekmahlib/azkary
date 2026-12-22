import 'package:get_storage/get_storage.dart';

import '../content/arabic_text.dart';
import '../content/content_repository.dart';
import '../storage/favorites_repository.dart';

/// ترحيل مفضلة 1.0.13 من النص الكامل إلى المعرّف، مرة واحدة
/// Moves 1.0.13 favourites from full texts to ids, once
///
/// المفتاح القديم لا يُمس ويبقى نسخة احتياطية، وما لا يطابق يُحفظ بنصه.
/// The old key is left untouched as a backup; what does not match is kept as is.
class FavoritesMigration {
  FavoritesMigration(this._content, this._favorites, [GetStorage? box])
      : _box = box ?? GetStorage();

  static const String legacyKey = 'azkar_favorites';
  static const String _doneKey = 'favorites_migrated';

  final ContentRepository _content;
  final FavoritesRepository _favorites;
  final GetStorage _box;

  Future<void> run() async {
    if (_box.read<bool>(_doneKey) ?? false) return;
    final index = _buildIndex();
    final result = {for (final f in _favorites.read()) f.key: f};
    var unmatched = 0;
    for (final row in _box.read<List<dynamic>>(legacyKey) ?? const []) {
      final legacy = (row as Map).cast<String, dynamic>();
      final favorite = _match(legacy, index) ??
          Favorite('legacy-${unmatched++}', legacy: legacy);
      // المكرر من الذكر نفسه يصير عنصراً واحداً / Repeats become one item
      result.putIfAbsent(favorite.key, () => favorite);
    }
    await _favorites.write(result.values.toList());
    await _box.write(_doneKey, true);
  }

  Map<String, List<_Candidate>> _buildIndex() {
    final index = <String, List<_Candidate>>{};
    void add(_Candidate c) =>
        index.putIfAbsent(ArabicText.normalize(c.text), () => []).add(c);
    for (final category in _content.categories) {
      for (final d in category.adhkar) {
        add(_Candidate(d.id, d.text, category.title, category.id));
      }
    }
    for (final surah in _content.surahs) {
      for (final d in surah.duas) {
        add(_Candidate(d.id, d.original, surah.name, null));
      }
    }
    return index;
  }

  Favorite? _match(
      Map<String, dynamic> legacy, Map<String, List<_Candidate>> index) {
    final text = legacy['zekr'] as String? ?? '';
    final candidates = index[ArabicText.normalize(text)];
    if (candidates == null) return null;
    final title = legacy['category'];
    // للنص الواحد أحياناً ضبطان أو بابان، فيُقدَّم الأقرب إلى المحفوظ
    // One text can have two spellings or categories: prefer the closest
    int score(_Candidate c) =>
        (c.text == text ? 2 : 0) + (c.title == title ? 1 : 0);
    final best = candidates.reduce((a, b) => score(b) > score(a) ? b : a);
    return Favorite(best.id, categoryId: best.categoryId);
  }
}

class _Candidate {
  const _Candidate(this.id, this.text, this.title, this.categoryId);

  final String id;
  final String text;
  final String title;
  final String? categoryId;
}
