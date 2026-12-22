import 'dart:convert';

import 'package:flutter/services.dart';

import '../models/content_models.dart';

/// محتوى التطبيق، يُحمّل مرة واحدة إلى الذاكرة عند البداية
/// The app's content, loaded into memory once at startup
class ContentRepository {
  ContentRepository({
    required this.groups,
    required this.categories,
    required this.surahs,
    required this.tib,
    this.shelves = const [],
    required List<Dhikr> adhkar,
  }) : _adhkar = {
          for (final d in adhkar) d.id: d,
          for (final shelf in shelves)
            for (final c in shelf.categories)
              for (final d in c.adhkar) d.id: d,
        };

  static const String _dir = 'assets/content';

  final List<DhikrGroup> groups;
  final List<DhikrCategory> categories;
  final List<SurahDuas> surahs;
  final List<TibChapter> tib;

  /// الرقية والأدعية الجامعة، ولا يصلها إلا المعتمد في `docs/content-review.md`
  /// Ruqyah and duas; only what `docs/content-review.md` approves gets here
  final List<DhikrShelf> shelves;
  final Map<String, Dhikr> _adhkar;

  static Future<ContentRepository> load([AssetBundle? bundle]) async {
    final assets = bundle ?? rootBundle;
    final [adhkarJson, categoriesJson, quranJson, tibJson, shelvesJson] =
        await Future.wait([
      for (final name in const [
        'adhkar',
        'categories',
        'quran_duas',
        'tib',
        'collections',
      ])
        assets.loadString('$_dir/$name.json'),
    ]);

    final adhkar = [
      for (final json in _list(jsonDecode(adhkarJson), 'adhkar'))
        Dhikr.fromJson(json),
    ];
    final byId = {for (final d in adhkar) d.id: d};
    final index = jsonDecode(categoriesJson);
    return ContentRepository(
      adhkar: adhkar,
      groups: [
        for (final g in _list(index, 'groups'))
          DhikrGroup(id: g['id'] as String, title: g['title'] as String),
      ],
      categories: [
        for (final c in _list(index, 'categories'))
          DhikrCategory(
            id: c['id'] as String,
            title: c['title'] as String,
            groupId: c['group'] as String,
            adhkar: [
              for (final e in _list(c, 'entries'))
                byId[e['dhikr']]!.inCategory(e),
            ],
          ),
      ],
      surahs: [
        for (final s in _list(jsonDecode(quranJson), 'surahs'))
          SurahDuas(
            number: s['number'] as int,
            name: s['name'] as String,
            duas: [
              for (final d in _list(s, 'duas'))
                QuranDua(
                  id: d['id'] as String,
                  ayahs: d['ayahs'] as String,
                  original: d['text'] as String,
                  corrected: d['corrected'] as String?,
                ),
            ],
          ),
      ],
      shelves: [
        for (final s in _list(jsonDecode(shelvesJson), 'shelves'))
          DhikrShelf(
            id: s['id'] as String,
            title: s['title'] as String,
            categories: [
              for (final c in _list(s, 'categories'))
                DhikrCategory(
                  id: c['id'] as String,
                  title: c['title'] as String,
                  groupId: s['id'] as String,
                  adhkar: [
                    for (final d in _list(c, 'adhkar')) Dhikr.fromJson(d),
                  ],
                ),
            ],
          ),
      ],
      tib: [
        for (final c in _list(jsonDecode(tibJson), 'chapters'))
          TibChapter(
            id: c['id'] as String,
            title: c['title'] as String,
            pages: [
              for (final p in _list(c, 'pages'))
                TibPage(
                  number: p['page'] as String,
                  title: p['title'] as String,
                  text: p['text'] as String,
                  footnote: p['footnote'] as String,
                ),
            ],
          ),
      ],
    );
  }

  static List<Map<String, dynamic>> _list(dynamic json, String key) =>
      ((json as Map<String, dynamic>)[key] as List)
          .cast<Map<String, dynamic>>();

  /// كل الأبواب: الحصن ثم ما خارجه / Every category, Hisn first
  Iterable<DhikrCategory> get allCategories =>
      categories.followedBy(shelves.expand((s) => s.categories));

  DhikrShelf? shelf(String? id) => shelves.where((s) => s.id == id).firstOrNull;

  Iterable<Dhikr> get adhkar => _adhkar.values;

  Dhikr? dhikr(String id) => _adhkar[id];

  DhikrCategory? category(String? id) =>
      allCategories.where((c) => c.id == id).firstOrNull;

  SurahDuas? surah(int? number) =>
      surahs.where((s) => s.number == number).firstOrNull;
}
