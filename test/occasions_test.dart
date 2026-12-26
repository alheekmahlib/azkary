import 'dart:io';

import 'package:azkary/data/content/arabic_text.dart';
import 'package:azkary/data/content/content_repository.dart';
import 'package:azkary/data/content/content_search.dart';
import 'package:azkary/data/storage/favorites_repository.dart';
import 'package:azkary/features/reader/reading_collections.dart';
import 'package:azkary/features/today/occasions.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_storage/get_storage.dart';
import 'package:hijri_date/hijri_date.dart';

import '../tool/content_review.dart';
import 'trial_content.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late ContentRepository shipped;
  late ContentRepository trial;

  setUpAll(() async {
    final dir = await Directory.systemTemp.createTemp('azkary_test');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (_) async => dir.path,
    );
    await GetStorage.init();
    shipped = await ContentRepository.load();
    trial = await loadTrialContent();
  });

  group('occasions', () {
    // من جدول أم القرى نفسه، فلا تُكتب تواريخ يدوياً
    // From the Umm al-Qura table itself, so no date is typed by hand
    DateTime gregorian(int month, int day) =>
        HijriDate().hijriToGregorian(1448, month, day);

    List<Occasion> yearly(DateTime day, [int adjustment = 0]) =>
        Occasion.on(day, adjustment: adjustment)
            .where((o) => o != Occasion.friday)
            .toList();

    test('each falls on its Hijri days and nowhere else', () {
      expect(yearly(gregorian(8, 29)), isEmpty);
      expect(yearly(gregorian(9, 1)), [Occasion.ramadan]);
      expect(yearly(gregorian(9, 20)), [Occasion.ramadan]);
      expect(yearly(gregorian(9, 21)), [Occasion.lastTen]);
      expect(yearly(gregorian(10, 1)), [Occasion.eidFitr]);
      expect(yearly(gregorian(10, 2)), isEmpty);
      expect(yearly(gregorian(12, 1)), [Occasion.dhulHijjah]);
      expect(yearly(gregorian(12, 8)), [Occasion.dhulHijjah]);
      expect(yearly(gregorian(12, 9)), [Occasion.arafah]);
      expect(yearly(gregorian(12, 10)), [Occasion.eidAdha]);
      expect(yearly(gregorian(12, 11)), isEmpty);
    });

    test('the adjustment moves the Hijri date but never Friday', () {
      final arafah = gregorian(12, 9);
      expect(yearly(arafah, 1), [Occasion.eidAdha]);
      expect(yearly(arafah, -1), [Occasion.dhulHijjah]);
      for (final adjustment in [-2, 0, 2]) {
        expect(Occasion.on(DateTime(2026, 12, 25), adjustment: adjustment),
            contains(Occasion.friday));
        expect(Occasion.on(DateTime(2026, 12, 24), adjustment: adjustment),
            isNot(contains(Occasion.friday)));
      }
    });

    test('every occasion has something to read today', () {
      for (final o in Occasion.values) {
        expect(o.categories(shipped), isNotEmpty, reason: o.name);
      }
      expect(Occasion.lastTen.categories(trial).first.id, 'dua-qadr');
    });
  });

  group('approved content', () {
    test('shelves open, and Quran is set in Uthmani', () {
      expect(trial.shelves.map((s) => s.id), ['ruqyah', 'duas', 'family']);
      expect(
          trial
              .shelf('ruqyah')!
              .categories
              .fold(0, (n, c) => n + c.adhkar.length),
          33);
      final collections = ReadingCollections(trial, FavoritesRepository());
      final ayah = collections.find('cat-001')!.items.first;
      expect(ayah.quranFont, isTrue);
      expect(ArabicText.normalize(ayah.lead!), endsWith('الرجيم'));
      expect(ayah.fullText, startsWith(ayah.lead!));
      for (final item in collections.find('dua-khatm')!.items) {
        expect(item.source, contains('غير مأثور'));
      }
      expect(ContentSearch(trial).search('مصرف القلوب'), isNotEmpty);
      final family = trial.shelf('family')!.categories;
      expect(family.map((c) => c.id), [
        'family-parents',
        'family-parents-deceased',
        'family-children',
        'family-offspring',
        'family-home',
      ]);
      for (final d in family.expand((c) => c.adhkar)) {
        expect(d.source, isNotEmpty, reason: d.id);
      }
      expect(collections.find('family-parents')!.items.first.quranFont, isTrue);
    });

    test('Uthmani ayahs say the same words as the text they replace', () {
      String skeleton(String text) => ArabicText.normalize(text)
          .replaceAll(RegExp('[^\u0621-\u064A]|[ءاويةه]'), '');
      for (final c in trial.categories.where((c) => c.id == 'cat-001')) {
        for (final d in c.adhkar.where((d) => d.uthmani != null)) {
          expect(skeleton('${d.lead ?? ''}${d.uthmani}'), skeleton(d.text),
              reason: d.id);
        }
      }
    });

    test('approval never changes a published text, repeat or virtue', () {
      for (final c in shipped.categories) {
        final other = trial.category(c.id)!;
        for (final (i, d) in c.adhkar.indexed) {
          expect(other.adhkar[i].text, d.text);
          expect(other.adhkar[i].repeat, d.repeat);
          expect(other.adhkar[i].source, d.source);
          if (d.virtue != null) expect(other.adhkar[i].virtue, d.virtue);
        }
      }
    });

    test('a prophet dua saved from its surah keeps the surah', () async {
      await GetStorage().erase();
      final favorites = FavoritesRepository();
      await favorites.add(const Favorite('quran-21-87'));
      expect(ReadingCollections(trial, favorites).favorites().single.origin,
          'سورة الأنبياء');
    });
  });

  test('a tick approves one text, and editing the text voids it', () {
    final file = File(
        '${Directory.systemTemp.createTempSync('azkary_review').path}/r.md');
    ContentReview offer(String second) => ContentReview(file)
      ..section('s', 'قسم', 'ملاحظة')
      ..add('a', 'الأول')
      ..add('b', second);

    final fresh = offer('الثاني')..write();
    expect(fresh.progress, (0, 2));
    file.writeAsStringSync(
        file.readAsStringSync().replaceFirst('- [ ] `b@', '- [x] `b@'));
    final ticked = offer('الثاني');
    expect(ticked.isApproved('a'), isFalse);
    expect(ticked.isApproved('b'), isTrue);
    ticked.write();
    expect(offer('الثاني').isApproved('b'), isTrue);
    expect(offer('الثاني المعدّل').isApproved('b'), isFalse);

    file.writeAsStringSync(file
        .readAsStringSync()
        .replaceFirst('- [ ] `section-s@', '- [x] `section-s@'));
    expect(offer('الثاني').progress, (2, 2));
    expect(offer('الثاني المعدّل').progress, (0, 2));
  });
}
