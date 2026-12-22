import 'dart:io';

import 'package:azkary/core/text/local_text.dart';
import 'package:azkary/core/time/day_clock.dart';
import 'package:azkary/core/translations/app_translations.dart';
import 'package:azkary/core/translations/feature_strings.dart';
import 'package:azkary/data/content/arabic_text.dart';
import 'package:azkary/data/content/content_repository.dart';
import 'package:azkary/data/content/content_search.dart';
import 'package:azkary/data/storage/progress_repository.dart';
import 'package:azkary/data/storage/settings_repository.dart';
import 'package:azkary/features/reader/reading_session.dart';
import 'package:flutter/material.dart' show Locale;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    final dir = await Directory.systemTemp.createTemp('azkary_test');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (_) async => dir.path,
    );
    await GetStorage.init();
    await GetStorage.init(ProgressRepository.container);
  });

  group('DayClock', () {
    test('periods change at the agreed hours', () {
      DayPart at(int h, [int m = 0]) =>
          DayClock.periodOf(DateTime(2026, 12, 21, h, m));
      expect(at(3, 59), DayPart.night);
      expect(at(4), DayPart.fajr);
      expect(at(7), DayPart.day);
      expect(at(15, 29), DayPart.day);
      expect(at(15, 30), DayPart.evening);
      expect(at(19), DayPart.night);
    });

    test('the day lasts until dawn, across a year boundary too', () {
      expect(DayClock.dayKey(DateTime(2026, 12, 21, 23, 59)), '2026-12-21');
      expect(DayClock.dayKey(DateTime(2026, 12, 22, 3, 59)), '2026-12-21');
      expect(DayClock.dayKey(DateTime(2026, 12, 22, 4)), '2026-12-22');
      expect(DayClock.dayKey(DateTime(2027, 1, 1, 1)), '2026-12-31');
    });
  });

  group('ReadingSession', () {
    const items = [
      ReadingItem(id: 'a', text: 'a'),
      ReadingItem(id: 'b', text: 'b', repeat: 3),
      ReadingItem(id: 'c', text: 'c'),
    ];

    test('counts, completes and finishes', () {
      final s = ReadingSession(items);
      expect(s.tap(), TapResult.itemCompleted);
      expect(s.tap(), TapResult.ignored);
      s.index = s.nextIncomplete()!;
      expect([s.tap(), s.tap()], everyElement(TapResult.counted));
      expect(s.tap(), TapResult.itemCompleted);
      s.index = s.nextIncomplete()!;
      expect(s.tap(), TapResult.allCompleted);
      expect(s.counts, {'a': 1, 'b': 3, 'c': 1});
    });

    test('resumes at the first incomplete dhikr', () {
      final s = ReadingSession(items, counts: {'a': 1, 'b': 2});
      expect(s.index, 1);
      expect(s.count, 2);
    });

    test('a skipped dhikr is returned to before finishing', () {
      final s = ReadingSession(items)..index = 1;
      s
        ..tap()
        ..tap()
        ..tap();
      s.index = s.nextIncomplete()!;
      expect(s.index, 2);
      expect(s.tap(), TapResult.itemCompleted);
      expect(s.nextIncomplete(), 0);
    });

    test('undo reverts the last count wherever it was', () {
      final s = ReadingSession(items)..tap();
      s.index = 2;
      s.undo();
      expect((s.index, s.countAt(0), s.canUndo), (0, 0, false));
    });

    test('undo works after resuming', () {
      final s = ReadingSession(items, counts: {'a': 1})..undo();
      expect((s.index, s.count), (0, 0));
    });

    test('opens a requested dhikr, and stored counts never overflow', () {
      expect(ReadingSession(items, startId: 'c').index, 2);
      expect(ReadingSession(items, counts: {'b': 9}).countAt(1), 3);
    });
  });

  group('ProgressRepository', () {
    late DateTime now;
    late ProgressRepository progress;

    setUp(() async {
      await GetStorage(ProgressRepository.container).erase();
      now = DateTime(2026, 12, 21, 8);
      progress = ProgressRepository(now: () => now);
    });

    test('keeps counts per category and resets on a new day', () async {
      await progress.save('cat-001', {'x': 2}, completed: true);
      await progress.save('cat-002', {'x': 1}, completed: false);
      expect(progress.counts('cat-001'), {'x': 2});
      expect(progress.counts('cat-002'), {'x': 1});
      now = DateTime(2026, 12, 22, 2);
      expect(progress.counts('cat-001'), {'x': 2});
      now = DateTime(2026, 12, 22, 5);
      expect(progress.counts('cat-001'), isEmpty);
      expect(progress.completed(), isEmpty);
    });

    test('past days keep completions but not counts', () async {
      await progress.save('cat-001', {'x': 2}, completed: true);
      now = DateTime(2026, 12, 22, 5);
      await progress.save('cat-002', {'x': 1}, completed: false);
      expect(progress.completed('2026-12-21'), {'cat-001'});
      final stored =
          GetStorage(ProgressRepository.container).read<Map>('day_2026-12-21');
      expect(stored!.keys, ['done']);
    });

    test('reading again keeps the completion until it is undone', () async {
      await progress.save('cat-001', {'x': 1}, completed: true);
      await progress.save('cat-001', {}, completed: false);
      expect(progress.completed(), {'cat-001'});
      await progress.removeCompletion('cat-001');
      expect(progress.completed(), isEmpty);
    });
  });

  test('old themes: dark becomes night, others automatic', () async {
    final box = GetStorage();
    for (final (old, expected) in [
      (null, AppearanceMode.auto),
      ('green', AppearanceMode.auto),
      ('blue', AppearanceMode.auto),
      ('dark', AppearanceMode.night),
    ]) {
      await box.erase();
      if (old != null) await box.write(SettingsRepository.legacyThemeKey, old);
      expect(SettingsRepository().appearance, expected, reason: '$old');
    }
    await SettingsRepository().setAppearance(AppearanceMode.day);
    expect(SettingsRepository().appearance, AppearanceMode.day);
  });

  group('search', () {
    late ContentRepository content;
    late ContentSearch search;

    setUpAll(() async {
      content = await ContentRepository.load();
      search = ContentSearch(content);
    });

    test('ignores diacritics, hamza and tatweel', () {
      final plain = search.search('اعوذ بكلمات الله التامات');
      expect(plain, isNotEmpty);
      expect(search.search('أَعُوذُ بِكَلِمَاتِ اللَّهِ التَّامَّاتِ').length,
          plain.length);
    });

    test('titles come first', () {
      final hits = search.search('النوم');
      expect(hits.first.itemId, isNull);
      expect(hits.map((h) => h.title), contains('أذكار النوم'));
    });

    test('finds by source and by virtue', () {
      expect(search.search('الترمذي'), isNotEmpty);
      expect(
          search.search('أجير من الجن').map((h) => h.itemId), contains('hisn-001'));
    });

    test('Uthmani text is found by modern spelling', () {
      final hits = search.search('القوم الكافرين');
      expect(hits.where((h) => h.isQuran), isNotEmpty);
    });

    test('scattered words match, nonsense and one letter do not', () {
      expect(search.search('الصباح أذكار'), isNotEmpty);
      expect(search.search('قهوة'), isEmpty);
      expect(search.search('ا'), isEmpty);
    });

    test('every highlighted range is the words searched for', () {
      for (final query in ['سبحان الله', 'القوم الكافرين', 'اللهم اني', 'ربنا']) {
        final hits = search.search(query);
        expect(hits, isNotEmpty, reason: query);
        for (final hit in hits) {
          final (start, end) = hit.match!;
          final part = hit.text.substring(start, end);
          final forms = [
            ArabicText.index(part).text,
            ArabicText.index(part, daggerAlef: true).text,
          ];
          expect(
            forms.any((f) =>
                f == ArabicText.normalize(query) ||
                f == ArabicText.normalize(query.split(' ').first)),
            isTrue,
            reason: '$query -> $part',
          );
        }
      }
    });
  });

  group('strings', () {
    test('every language has every key', () {
      final ar = featureStrings['ar']!.keys.toSet();
      expect(featureStrings['en']!.keys.toSet(), ar);
      expect(featureStrings['es']!.keys.toSet(), ar);
    });

    test('Arabic counts take the right noun form', () {
      Get
        ..locale = const Locale('ar')
        ..clearTranslations()
        ..addTranslations(AppTranslations().keys);
      expect(counted('times', 1), 'مرة واحدة');
      expect(counted('times', 2), 'مرتان');
      expect(counted('times', 7), '٧ مرات');
      expect(counted('times', 100), '١٠٠ مرة');
      expect(counted('category', 133), '١٣٣ باباً');
      expect(counted('dhikr', 103), '١٠٣ أذكار');
    });
  });
}
