import 'dart:convert';
import 'dart:io';

import 'package:azkary/data/content/arabic_text.dart';
import 'package:azkary/data/content/content_repository.dart';
import 'package:azkary/data/migration/favorites_migration.dart';
import 'package:azkary/data/storage/favorites_repository.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_storage/get_storage.dart';

List<Map<String, dynamic>> _source(String name) =>
    (jsonDecode(File('tool/content_source/$name').readAsStringSync()) as List)
        .cast<Map<String, dynamic>>();

Map<String, dynamic> _asset(String name) =>
    jsonDecode(File('assets/content/$name.json').readAsStringSync())
        as Map<String, dynamic>;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late ContentRepository content;

  setUpAll(() async {
    final dir = await Directory.systemTemp.createTemp('azkary_test');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (_) async => dir.path,
    );
    await GetStorage.init();
    content = await ContentRepository.load();
  });

  group('content', () {
    test('every 1.0.13 row survives in its category and order', () {
      final rows = _source('hisn.json');
      final actual = [
        for (final c in content.categories)
          for (final d in c.adhkar)
            [d.text, '${d.repeat}', d.virtue ?? '', d.source ?? ''],
      ];
      final expected = [
        for (final title in {for (final r in rows) r['category']})
          for (final r in rows)
            if (r['category'] == title)
              [
                r['zekr'],
                r['count'],
                (r['description'] as String).trim(),
                (r['reference'] as String).trim(),
              ],
      ];
      expect(actual, expected);
      expect(content.categories, hasLength(133));
    });

    test('ids are unique, texts present and repeats positive', () {
      final ruqyah = (_asset('ruqyah')['adhkar'] as List).cast<Map>();
      final ids = [
        for (final d in content.adhkar) d.id,
        for (final s in content.surahs)
          for (final d in s.duas) d.id,
        for (final d in ruqyah) d['id'],
      ];
      expect(ids.toSet(), hasLength(ids.length));
      for (final d in content.adhkar) {
        expect(d.text.trim(), isNotEmpty, reason: d.id);
        expect(d.repeat, greaterThan(0), reason: d.id);
      }
      expect(ruqyah, hasLength(33));
      expect(ruqyah.every((d) => (d['repeat'] as int) > 0), isTrue);
    });

    test('only the known dhikr lacks a source', () {
      expect([
        for (final d in content.adhkar)
          if (d.source == null) d.id,
      ], [
        'hisn-088'
      ]);
    });

    test('titles have no presentation forms and every group is used', () {
      final forms = RegExp('[\uFE70-\uFEFC]');
      expect(content.categories.where((c) => forms.hasMatch(c.title)), isEmpty);
      expect(content.categories.map((c) => c.groupId).toSet(),
          content.groups.map((g) => g.id).toSet());
    });
  });

  test('normalize ignores tashkeel, hamza, tatweel and digit shapes', () {
    expect(ArabicText.normalize('اللّهُـمَّ  أَعـوذُ، ٢٧'), 'اللهم اعوذ 27');
    expect(ArabicText.normalize('ٱلۡمُؤۡمِنَةُ'),
        ArabicText.normalize('المومنه'));
    expect(ArabicText.normalize('النبي ﷺ'), 'النبي صلي الله عليه وسلم');
  });

  group('favorites', () {
    late GetStorage box;
    late FavoritesRepository favorites;

    setUp(() async {
      box = GetStorage();
      await box.erase();
      favorites = FavoritesRepository();
    });

    Future<void> migrate(List<Map<String, dynamic>> legacy) async {
      await box.write(FavoritesMigration.legacyKey, legacy);
      await FavoritesMigration(content, favorites).run();
    }

    test('every 1.0.13 dhikr and dua maps to an id', () async {
      final quran = jsonDecode(
              File('tool/content_source/quran_azkar.json').readAsStringSync())
          as Map<String, dynamic>;
      await migrate([
        for (final r in _source('hisn.json')) {...r, 'id': 0},
        for (final s in quran['surahs'] as List)
          for (final a in s['ayahs'] as List)
            {'id': 0, 'category': s['name'], 'zekr': a['ayah']},
      ]);
      final result = favorites.read();
      expect(result.where((f) => f.legacy != null), isEmpty);
      expect(
          result.map((f) => f.key).toSet(),
          {
            for (final d in content.adhkar) d.id,
            for (final s in content.surahs)
              for (final d in s.duas) d.id,
          });
    });

    test('unknown texts are kept whole and the old key is untouched',
        () async {
      final unknown = {
        'id': 4,
        'category': 'باب',
        'count': '3',
        'description': 'وصف',
        'reference': 'مصدر',
        'zekr': 'نص لا يوجد في المحتوى',
      };
      final known = {..._source('hisn.json').first, 'id': 5};
      await migrate([unknown, known, known]);
      final result = favorites.read();
      expect(result.map((f) => f.key), ['legacy-0', 'hisn-001']);
      expect(result.first.legacy, unknown);
      expect(result.last.categoryId, 'cat-001');
      expect(box.read<List>(FavoritesMigration.legacyKey), hasLength(3));
    });

    test('keeps the spelling and category that were saved', () async {
      final rows = _source('hisn.json');
      await migrate([rows[241], rows[26]]);
      final result = favorites.read();
      expect(result.map((f) => f.key), ['hisn-242', 'hisn-003']);
      expect(content.category(result.last.categoryId)!.title, 'أذكار المساء');
    });

    test('runs once, and never brings back a removed favorite', () async {
      await migrate([_source('hisn.json').first]);
      await favorites.remove('hisn-001');
      await FavoritesMigration(content, favorites).run();
      expect(favorites.read(), isEmpty);
    });

    test('adding twice keeps one', () async {
      expect(await favorites.add(const Favorite('hisn-001')), isTrue);
      expect(await favorites.add(const Favorite('hisn-001')), isFalse);
      expect(favorites.read(), hasLength(1));
    });
  });
}
