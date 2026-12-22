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
    required List<Dhikr> adhkar,
  }) : _adhkar = {for (final d in adhkar) d.id: d};

  static const String _dir = 'assets/content';

  final List<DhikrGroup> groups;
  final List<DhikrCategory> categories;
  final List<SurahDuas> surahs;
  final Map<String, Dhikr> _adhkar;

  static Future<ContentRepository> load([AssetBundle? bundle]) async {
    final assets = bundle ?? rootBundle;
    final [adhkarJson, categoriesJson, quranJson] = await Future.wait([
      for (final name in const ['adhkar', 'categories', 'quran_duas'])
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
                  text: d['text'] as String,
                ),
            ],
          ),
      ],
    );
  }

  static List<Map<String, dynamic>> _list(dynamic json, String key) =>
      ((json as Map<String, dynamic>)[key] as List)
          .cast<Map<String, dynamic>>();

  Iterable<Dhikr> get adhkar => _adhkar.values;

  Dhikr? dhikr(String id) => _adhkar[id];

  DhikrCategory? category(String? id) =>
      categories.where((c) => c.id == id).firstOrNull;

  DhikrCategory? categoryByTitle(String title) =>
      categories.where((c) => c.title == title).firstOrNull;
}
