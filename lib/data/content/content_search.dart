import '../models/content_models.dart';
import 'arabic_text.dart';
import 'content_repository.dart';

/// نتيجة بحث تقود إلى باب أو سورة، وقد تحدد ذكراً فيه
/// A result leading to a category or surah, perhaps to one dhikr in it
class SearchHit {
  const SearchHit({
    required this.collectionId,
    required this.title,
    required this.text,
    required this.match,
    this.itemId,
    this.isQuran = false,
  });

  final String collectionId;
  final String? itemId;

  /// الباب أو السورة / The category or surah
  final String title;

  /// النص الذي وُجدت فيه الكلمة / The text the words were found in
  final String text;

  /// موضع التظليل في [text] / Highlighted range in [text]
  final (int, int)? match;
  final bool isQuran;
}

/// بحث محلي يتجاهل التشكيل والهمزات والتطويل
/// Local search that ignores diacritics, hamza forms and tatweel
class ContentSearch {
  ContentSearch(this._content);

  static const int minLength = 2;

  final ContentRepository _content;
  late final List<_Entry> _entries = _buildEntries();

  List<SearchHit> search(String query) {
    final phrase = ArabicText.normalize(query);
    if (phrase.replaceAll(' ', '').length < minLength) return const [];
    final words = phrase.split(' ');
    final scored = <(int, SearchHit)>[];
    for (final entry in _entries) {
      if (entry.match(phrase, words) case (final score, final hit)?) {
        scored.add((score, hit));
      }
    }
    // الترتيب داخل كل درجة هو ترتيب الكتاب / Ties keep the book's order
    return [
      for (var score = 0; score < _Entry.scores; score++)
        for (final (s, hit) in scored)
          if (s == score) hit,
    ];
  }

  List<_Entry> _buildEntries() {
    final seen = <String>{};
    return [
      for (final c in _content.allCategories)
        _Entry(c.id, c.title, [_Field(c.title)]),
      for (final c in _content.categories)
        for (final d in c.adhkar)
          // الذكر الوارد في بابين يظهر مرة / A shared dhikr is listed once
          if (seen.add(d.id)) _dhikrEntry(c, d),
      for (final s in _content.surahs)
        for (final d in s.duas)
          if (seen.add(d.id))
            _Entry(
              'quran-${s.number}',
              s.name,
              [_Field(d.text, uthmani: true)],
              itemId: d.id,
            ),
      for (final shelf in _content.shelves)
        for (final c in shelf.categories)
          for (final d in c.adhkar)
            if (seen.add(d.id)) _dhikrEntry(c, d),
    ];
  }

  _Entry _dhikrEntry(DhikrCategory c, Dhikr d) => _Entry(
        c.id,
        c.title,
        [
          _Field(d.text, uthmani: d.text == d.uthmani),
          if (d.virtue case final virtue?) _Field(virtue),
          if (d.source case final source?) _Field(source),
        ],
        itemId: d.id,
      );
}

class _Field {
  _Field(this.original, {this.uthmani = false})
      : variants = [
          ArabicText.index(original),
          if (uthmani) ArabicText.index(original, daggerAlef: true),
        ];

  final String original;
  final bool uthmani;
  final List<NormalizedText> variants;

  (int, int)? find(String phrase) {
    for (final v in variants) {
      if (v.find(phrase, original) case final range?) return range;
    }
    return null;
  }
}

class _Entry {
  _Entry(this.collectionId, this.title, this.fields, {this.itemId});

  /// عنوان، ثم نص، ثم فضل أو مصدر، ثم كلمات متفرقة
  /// Title, then text, then virtue or source, then scattered words
  static const int scores = 4;

  final String collectionId;
  final String? itemId;
  final String title;
  final List<_Field> fields;

  (int, SearchHit)? match(String phrase, List<String> words) {
    for (final (i, field) in fields.indexed) {
      if (field.find(phrase) case final range?) {
        return (itemId == null ? 0 : (i == 0 ? 1 : 2), _hit(field, range));
      }
    }
    if (words.length < 2) return null;
    final all = words.every((w) => fields.any((f) => f.find(w) != null));
    if (!all) return null;
    final field = fields.firstWhere((f) => f.find(words.first) != null);
    return (3, _hit(field, field.find(words.first)));
  }

  SearchHit _hit(_Field field, (int, int)? range) => SearchHit(
        collectionId: collectionId,
        itemId: itemId,
        title: title,
        text: field.original,
        match: range,
        isQuran: field.uthmani,
      );
}
