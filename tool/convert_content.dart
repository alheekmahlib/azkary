// تحويل محتوى الإصدار 1.0.13 إلى البنية الجديدة ذات المعرّفات الثابتة
// Converts the 1.0.13 content into the new structure with stable ids
//
//   dart run tool/convert_content.dart
//   dart run tool/convert_content.dart --approve-all <dir>
//       يكتب كل شيء معتمداً في مجلد آخر، للاختبار والتجربة فقط
//       Writes everything as approved to another folder, for trials only
//
// النصوص تُنقل حرفاً بحرف، وكل ما يحتاج تصحيحاً يُدرج في التقرير فقط.
// Texts are copied byte for byte; anything to correct is only reported.
import 'dart:convert';
import 'dart:io';

import 'package:azkary/data/content/arabic_text.dart';

import 'content_review.dart';

const _source = 'tool/content_source';
var _output = 'assets/content';
const _reportPath = 'docs/content-report.md';

typedef Row = Map<String, dynamic>;

/// أرقام الأبواب بترتيبها في الأصل / Category numbers in source order
const Map<String, (String, List<(int, int)>)> _groups = {
  'daily': ('اليوم والليلة', [(1, 9), (12, 13)]),
  'sleep': ('النوم', [(29, 32)]),
  'prayer': ('الطهارة والصلاة', [(10, 11), (14, 28), (33, 34)]),
  'distress': (
    'الهم والكرب والاستعاذة',
    [
      (35, 47), (83, 83), (89, 89), (93, 93), (95, 95), //
      (107, 107), (123, 124), (127, 127), (129, 129),
    ]
  ),
  'illness': ('المرض والجنائز', [(50, 61), (125, 126)]),
  'travel': ('السفر', [(96, 98), (100, 106)]),
  'food': ('الطعام والصيام', [(69, 77)]),
  'hajj': ('الحج والعمرة', [(116, 122), (128, 128)]),
  'weather': ('المطر والريح والهلال', [(62, 68)]),
  'people': (
    'الأهل والناس',
    [
      (48, 49), (78, 82), (84, 88), (90, 92), (94, 94), //
      (99, 99), (109, 115),
    ]
  ),
  'forgiveness': ('الاستغفار والتسبيح', [(108, 108), (130, 133)]),
};

/// في الأصل رقم ترتيبي بدل رقم السورة / The source has ordinals, not numbers
const Map<String, int> _surahNumbers = {
  'الفاتحة': 1, 'البقرة': 2, 'آل عمران': 3, 'النساء': 4, 'الأعراف': 7, //
  'يونس': 10, 'هود': 11, 'يوسف': 12, 'إبراهيم': 14, 'الإسراء': 17,
  'الكهف': 18, 'مريم': 19, 'طه': 20, 'الأنبياء': 21, 'المؤمنون': 23,
  'الفرقان': 25, 'الشعراء': 26, 'النمل': 27, 'القصص': 28, 'العنكبوت': 29,
  'غافر': 40, 'الدخان': 44, 'الأحقاف': 46, 'الحشر': 59, 'الممتحنة': 60,
  'التحريم': 66, 'نوح': 71, 'الفلق': 113, 'الناس': 114,
};

/// صاحب الدعاء كما في سياق الآيات / Who says the dua, from its ayahs
const Map<String, String> _prophets = {
  'quran-7-23': 'آدم وزوجه عليهما السلام',
  'quran-11-47': 'نوح عليه السلام',
  'quran-71-26-28': 'نوح عليه السلام',
  'quran-2-127-128': 'إبراهيم وإسماعيل عليهما السلام',
  'quran-14-38': 'إبراهيم عليه السلام',
  'quran-14-40': 'إبراهيم عليه السلام',
  'quran-14-41': 'إبراهيم عليه السلام',
  'quran-26-83-89': 'إبراهيم عليه السلام',
  'quran-26-169': 'لوط عليه السلام',
  'quran-29-30': 'لوط عليه السلام',
  'quran-12-101': 'يوسف عليه السلام',
  'quran-7-89': 'شعيب عليه السلام',
  'quran-28-16': 'موسى عليه السلام',
  'quran-20-25-28': 'موسى عليه السلام',
  'quran-7-151': 'موسى عليه السلام',
  'quran-7-155': 'موسى عليه السلام',
  'quran-21-83': 'أيوب عليه السلام',
  'quran-27-19': 'سليمان عليه السلام',
  'quran-21-87': 'يونس عليه السلام',
  'quran-3-38': 'زكريا عليه السلام',
  'quran-19-4-5': 'زكريا عليه السلام',
  'quran-21-89': 'زكريا عليه السلام',
};

/// أقسام المصدر المرشح التي يتغير فضل ذكرها بوقته
/// Candidate sections whose virtues depend on the time they are said
const Map<String, String> _timedSections = {
  'morning': 'cat-001', 'evening': 'cat-002', 'wake': 'cat-003', //
  'prayer': 'cat-027', 'sleep': 'cat-029',
};

/// محارف العرض الواردة في العناوين / Presentation forms found in titles
const _presentationForms = {
  'ﺗ': 'ت', 'ﻬ': 'ه', 'ﻟ': 'ل', 'ﻤ': 'م', 'ﺠ': 'ج', //
};

/// تصحيحات إملائية في العناوين وحدها / Spelling fixes, titles only
const _titleFixes = {'متزلا': 'منزلا'};

final _report = StringBuffer();

void main(List<String> args) {
  final approveAll = args.firstOrNull == '--approve-all';
  if (approveAll) _output = args[1];
  Directory(_output).createSync(recursive: true);
  _report.writeln('# تقرير تحويل المحتوى\n\n'
      'يولّده `dart run tool/convert_content.dart`. لم يُعدَّل أي نص شرعي؛ '
      'ما يلي للمراجعة البشرية.\n');
  final review =
      ContentReview(File('docs/content-review.md'), approveAll: approveAll);
  final fresh = _read('new_content.json') as Row;
  final adhkar = _convertHisn(fresh, review);
  _convertQuranDuas(fresh, review);
  _convertCollections(adhkar, fresh, review);
  _convertTib();
  final (approved, total) = review.progress;
  stdout.writeln('Approved $approved of $total new texts'
      '${approveAll ? ' (trial in $_output)' : ''}');
  if (approveAll) return;
  review.write();
  File(_reportPath).writeAsStringSync(_report.toString());
}

List<Row> _convertHisn(Row fresh, ContentReview review) {
  final rows = _readList('hisn.json');
  final titles = <String>[
    ...{for (final r in rows) r['category'] as String}
  ];
  final groupOf = <int, String>{
    for (final MapEntry(key: id, value: (_, ranges)) in _groups.entries)
      for (final (from, to) in ranges)
        for (var n = from; n <= to; n++) n: id,
  };
  if (groupOf.length != titles.length) {
    throw StateError('Groups cover ${groupOf.length} of ${titles.length}');
  }

  final byText = <String, Row>{};
  final merged = <String, List<String>>{};
  final categories = <Row>[];
  final changedTitles = <String>[];

  for (final (i, rawTitle) in titles.indexed) {
    final title = _cleanTitle(rawTitle);
    if (title != rawTitle) changedTitles.add('`$rawTitle` ← `$title`');
    final entries = <Row>[];
    for (final (index, row) in rows.indexed) {
      if (row['category'] != rawTitle) continue;
      final fields = _fields(row);
      final dhikr = byText.putIfAbsent(row['zekr'] as String,
          () => {'id': 'hisn-${_pad(index + 1)}', ...fields});
      merged.putIfAbsent(dhikr['id'] as String, () => []).add(title);
      entries.add({
        'dhikr': dhikr['id'],
        // ما يختلف في هذا الباب عن الذكر الموحّد / What differs in this category
        for (final key in const ['repeat', 'virtue', 'source'])
          if (fields[key] != dhikr[key]) key: fields[key] ?? '',
      });
    }
    categories.add({
      'id': 'cat-${_pad(i + 1)}',
      'title': title,
      'group': groupOf[i + 1],
      'entries': entries,
    });
  }

  final adhkar = byText.values.toList();
  _enrich(adhkar, categories, fresh, review);
  _write('adhkar.json', {'adhkar': adhkar});
  _write('categories.json', {
    'groups': [
      for (final MapEntry(key: id, value: (title, _)) in _groups.entries)
        {'id': id, 'title': title},
    ],
    'categories': categories,
  });

  _report.writeln('## الحصيلة\n\n'
      '- الأصل: ${rows.length} نصاً في ${titles.length} باباً.\n'
      '- بعد التوحيد: ${adhkar.length} ذكراً.\n'
      '- بلا فضل: ${adhkar.where((d) => d['virtue'] == null).length}، '
      'وبلا مصدر: ${adhkar.where((d) => d['source'] == null).map((d) => d['id']).join('، ')}.\n');
  _section('عناوين نُظّفت', changedTitles);
  _section('أذكار وُحّدت (نص متطابق حرفياً)', [
    for (final MapEntry(key: id, value: cats) in merged.entries)
      if (cats.length > 1) '`$id`: ${cats.join('، ')}',
  ]);
  _section('الذكر نفسه بضبط أو ترقيم مختلف (لم يُوحّد)', _sameWords(adhkar));
  _section('نصوص متقاربة جداً (لم توحّد)', _similar(adhkar));
  _flag(adhkar, 'ترقيم أو حواشٍ داخل النص', RegExp(r'[0-9٠-٩]|\[|\]'));
  _flag(adhkar, 'تعليمات أو عدد داخل النص، والتكرار المسجل قد لا يوافقه',
      RegExp(r'(^| )(ثلاثا|مرات|مره|مرتين|اربعا|عشرا|ماه مره)( |$)'),
      normalized: true, note: (d) => 'المسجل ${d['repeat']}');
  _flag(adhkar, 'كسرتان محتملتا الخطأ في «شيء قدير»',
      RegExp('شَيْءِ قَد[ِـ]*يرِ|شَيْءِ'));
  _flag(adhkar, 'محارف عرض أو تطويل داخل النص', RegExp('[\uFE70-\uFEFC]'));
  _report.writeln('- نصوص فيها تطويل (ـ): '
      '${adhkar.where((d) => (d['text'] as String).contains('ـ')).length}.\n');
  return adhkar;
}

String _duaId(Row surah, Row dua) =>
    'quran-${_surahNumbers[surah['name']]}-${dua['ayahNumber']}';

void _convertQuranDuas(Row fresh, ContentReview review) {
  final surahs = (_read('quran_azkar.json') as Row)['surahs'] as List;
  final fixes = (fresh['fixes'] as Row).cast<String, String>();
  review.section('fixes', 'تصحيح نص موجود',
      'النص المقترح من المصحف، والحالي هو المنشور في 1.0.13.');
  for (final s in surahs) {
    for (final a in s['ayahs'] as List) {
      final id = _duaId(s as Row, a as Row);
      if (fixes[id] case final fixed?) {
        review.add(id, fixed, {'الحالي': a['ayah'] as String});
      }
    }
  }
  _write('quran_duas.json', {
    'surahs': [
      for (final s in surahs)
        {
          'number': _surahNumbers[s['name']]!,
          'name': s['name'],
          'duas': [
            for (final a in s['ayahs'] as List)
              {
                'id': _duaId(s as Row, a as Row),
                'ayahs': a['ayahNumber'],
                'text': a['ayah'],
                if (fixes[_duaId(s, a)] case final fixed?
                    when review.isApproved(_duaId(s, a)))
                  'corrected': fixed,
              },
          ],
        },
    ],
  });
  // آية كُتبت مرتين في حقل واحد: نصفا النص متطابقان
  // An ayah written twice in one field: both halves of the text match
  _section('أدعية القرآن: نص مكرر داخل الدعاء نفسه', [
    for (final s in surahs)
      for (final a in s['ayahs'] as List)
        if (_isDoubled(a['ayah'] as String))
          '`${_duaId(s as Row, a)}`: '
              '${_excerpt({'text': a['ayah']})}',
  ]);
}

bool _isDoubled(String text) {
  final words = ArabicText.normalize(text)
      .replaceAll(RegExp('[0-9٠-٩]'), ' ')
      .split(' ')
      .where((w) => w.isNotEmpty)
      .toList();
  final half = words.length ~/ 2;
  return words.length > 5 &&
      words.length.isEven &&
      words.take(half).join(' ') == words.skip(half).join(' ');
}

/// يعرض الفضل والتخريج والرسم العثماني على المراجعة، ويضيف المعتمد
/// Offers virtues, gradings and Uthmani texts; adds what was approved
void _enrich(
    List<Row> adhkar, List<Row> categories, Row fresh, ContentReview review) {
  final byId = {for (final d in adhkar) d['id'] as String: d};
  final evidence = fresh['evidence'] as Row;

  final uthmani = (fresh['uthmani'] as Row).cast<String, Row>();
  review.section('uthmani', 'آيات الحصن بالرسم العثماني',
      'تُعرض بدل الرسم المختلط، والاستعاذة تبقى بلفظها فوق الآية.');
  uthmani.forEach((id, v) => review.add('$id-uthmani', v['text'] as String, {
        'قبلها': v['lead'] as String?,
        'الحالي': byId[id]!['text'] as String,
      }));
  uthmani.forEach((id, v) {
    if (!review.isApproved('$id-uthmani')) return;
    byId[id]!['uthmani'] = v['text'];
    if (v['lead'] != null) byId[id]!['lead'] = v['lead'];
  });

  final homes = <String, List<String>>{};
  for (final c in categories) {
    for (final e in c['entries'] as List) {
      homes.putIfAbsent(e['dhikr'] as String, () => []).add(c['id'] as String);
    }
  }
  final byWords = <String, List<String>>{};
  for (final d in adhkar) {
    byWords
        .putIfAbsent(ArabicText.normalize(d['text'] as String), () => [])
        .add(d['id'] as String);
  }
  final skipped = <String>[];
  final offered = <String, (Row, String?, String)>{};
  review.section(
      'enrichment',
      'الفضل والتخريج لأذكار الحصن',
      'مرشّحات من بيانات مشروع nahtadi لما يطابق نصه نص الحصن. '
          'لا يُقترح فضل لذكر له فضل من قبل.');
  for (final section in _readList('nahtadi_adhkar.json')) {
    for (final item in (section['items'] as List).cast<Row>()) {
      final ids = byWords[ArabicText.normalize(item['t'] as String)] ?? [];
      final places = [
        for (final id in ids)
          for (final c in homes[id]!)
            if (_timedSections[section['id']] == null ||
                _timedSections[section['id']] == c)
              (id, c),
      ];
      // نص قصير في أبواب عدة: لا يُعرف أيها المقصود
      // A short text in several categories: the intended one is unclear
      if (places.length != 1) {
        skipped.add('${section['name']}: ${_excerpt({'text': item['t']})}');
        continue;
      }
      final (id, categoryId) = places.single;
      final dhikr = byId[id]!;
      final category = categories.firstWhere((c) => c['id'] == categoryId);
      final entry = (category['entries'] as List)
          .cast<Row>()
          .firstWhere((e) => e['dhikr'] == id);
      final hasVirtue =
          ((entry['virtue'] ?? dhikr['virtue'] ?? '') as String).isNotEmpty;
      final virtue = hasVirtue ? null : item['fadl'] as String?;
      final key = '$categoryId/$id';
      if (offered.containsKey(key)) continue;
      offered[key] = (entry, virtue, item['src'] as String);
      final repeat = entry['repeat'] ?? dhikr['repeat'];
      review.add(key, dhikr['text'] as String, {
        'الباب': category['title'] as String,
        'الفضل المقترح': virtue,
        'التخريج المقترح': item['src'] as String,
        'المصدر الحالي': dhikr['source'] as String?,
        'تنبيه': '$repeat' == '${item['n']}'
            ? null
            : 'التكرار عندنا $repeat وفي المرشّح ${item['n']}',
        'القرينة': (evidence[id] as List?)?.join('، '),
      });
    }
  }
  offered.forEach((key, value) {
    if (!review.isApproved(key)) return;
    final (entry, virtue, grading) = value;
    if (virtue != null) entry['virtue'] = virtue;
    entry['grading'] = grading;
  });
  _section('مرشّحات لم تُطابق ذكراً واحداً بعينه (لم تُعرض)', skipped);
}

/// الرقية والأدعية الجامعة: أبواب جديدة خارج الحصن
/// Ruqyah and comprehensive duas: new categories outside Hisn
void _convertCollections(List<Row> adhkar, Row fresh, ContentReview review) {
  final evidence = fresh['evidence'] as Row;
  final shelves = <Row>[];

  void category(Row shelf, String id, String title, List<Row> items) {
    for (final d in items) {
      review.add('$id/${d['id']}', d['text'] as String, {
        'المصدر': d['source'] as String?,
        'الفضل': d['virtue'] as String?,
        'التكرار': d['repeat'] == 1 ? null : '${d['repeat']}',
        'القرينة': d['uthmani'] == null
            ? (evidence[d['id']] as List?)?.join('، ')
            : 'مطابق للمصحف',
      });
    }
    (shelf['categories'] as List)
        .add({'id': id, 'title': title, 'adhkar': items});
  }

  Row shelf(String id, String title) {
    final result = {'id': id, 'title': title, 'categories': <Row>[]};
    shelves.add(result);
    return result;
  }

  final rows = _readList('rwqya.json');
  final ruqyahItems = [
    for (final (i, r) in rows.indexed)
      {'id': 'ruqyah-${_pad(i + 1, 2)}', ..._fields(r)},
  ];
  final ruqyah = shelf('ruqyah', 'الرقية الشرعية');
  final titles = {for (final r in rows) r['category'] as String};
  for (final (i, title) in titles.indexed) {
    review.section('ruqyah-${i + 1}', title,
        'من `rwqya.json` في التطبيق، ولم يُعرض من قبل.');
    category(ruqyah, 'ruqyah-cat-${i + 1}', title, [
      for (final (j, r) in rows.indexed)
        if (r['category'] == title)
          {
            ...ruqyahItems[j],
            if (ruqyahItems[j]['type'] == 'quran')
              'uthmani': ruqyahItems[j]['text'],
          },
    ]);
  }

  final duas = shelf('duas', 'أدعية جامعة');
  List<Row> plain(String prefix, List<dynamic> items) => [
        for (final (i, d) in items.indexed)
          {
            'id': '$prefix-${_pad(i + 1, 2)}',
            'text': d['text'],
            'repeat': 1,
            'source': d['source'],
          },
      ];
  review.section('jawami', 'جوامع الدعاء من السنة',
      'النص منسوخ من الكتاب المذكور، ومعظمه من الصحيحين.');
  category(duas, 'dua-jawami', 'جوامع الدعاء',
      plain('jawami', fresh['jawami'] as List));

  final surahs = (_read('quran_azkar.json') as Row)['surahs'] as List;
  final quran = {
    for (final s in surahs)
      for (final a in s['ayahs'] as List)
        _duaId(s as Row, a as Row): (s['name'], a),
  };
  review.section('anbiya', 'أدعية الأنبياء',
      'الآيات من «أدعية القرآن»، والمراد مراجعة نسبة كل دعاء إلى صاحبه.');
  category(duas, 'dua-anbiya', 'أدعية الأنبياء', [
    for (final MapEntry(key: id, value: who) in _prophets.entries)
      {
        'id': id,
        'text': quran[id]!.$2['ayah'],
        'uthmani': quran[id]!.$2['ayah'],
        'repeat': 1,
        'source': 'دعاء $who، سورة ${quran[id]!.$1}، '
            '${quran[id]!.$2['ayahNumber']}',
      },
  ]);
  review.section('qadr', 'دعاء ليلة القدر', 'يظهر أيضاً في مناسبة رمضان.');
  category(duas, 'dua-qadr', 'دعاء ليلة القدر',
      plain('qadr', fresh['qadr'] as List));
  review.section(
      'khatm',
      'دعاء ختم القرآن',
      'غير مأثور بهذه الصيغة، ويظهر ذلك مع كل جزء منه. '
          'القرينة تبيّن الأجزاء الواردة في أحاديث.');
  category(duas, 'dua-khatm', 'دعاء ختم القرآن', [
    for (final (i, text) in (fresh['khatm'] as List).indexed)
      {
        'id': 'khatm-${_pad(i + 1, 2)}',
        'text': text,
        'repeat': 1,
        'source': 'دعاء غير مأثور بهذه الصيغة',
      },
  ]);

  final family = shelf('family', 'أدعية الأهل');
  for (final c in (fresh['family'] as List).cast<Row>()) {
    final id = c['id'] as String;
    final title = c['title'] as String;
    review.section(
        'family-$id',
        'أدعية الأهل: $title',
        'الآيات بنصها، والأحاديث منسوخة من الكتاب المذكور. '
            'والمراد أيضاً مراجعة وضع كل دعاء في بابه.');
    category(family, 'family-$id', title, [
      for (final (i, d) in (c['items'] as List).cast<Row>().indexed)
        {
          'id': '$id-${_pad(i + 1, 2)}',
          'text': d['text'],
          if (d['uthmani'] == true) 'uthmani': d['text'],
          'repeat': 1,
          if (d['virtue'] != null) 'virtue': d['virtue'],
          'source': d['source'],
        },
    ]);
  }

  for (final s in shelves) {
    final categories = (s['categories'] as List).cast<Row>();
    for (final c in categories) {
      (c['adhkar'] as List)
          .removeWhere((d) => !review.isApproved('${c['id']}/${d['id']}'));
    }
    categories.removeWhere((c) => (c['adhkar'] as List).isEmpty);
  }
  shelves.removeWhere((s) => (s['categories'] as List).isEmpty);
  _write('collections.json', {'shelves': shelves});

  final known = {
    for (final d in adhkar)
      ArabicText.normalize(d['text'] as String): d['id'] as String,
  };
  _section('الرقية: نصوص موجودة أيضاً في الحصن', [
    for (final d in ruqyahItems)
      if (known[ArabicText.normalize(d['text'] as String)] case final id?)
        '`${d['id']}` = `$id`',
  ]);
  _section('الرقية: آيات ينقصها رقم الآية الأخيرة', [
    for (final d in ruqyahItems)
      if (d['type'] == 'quran' &&
          !RegExp(r'[٠-٩]\s*$').hasMatch(d['text'] as String))
        '`${d['id']}` ${d['source']}',
  ]);
}

void _convertTib() {
  final chapters = (_read('altib.json') as Row)['class'] as List;
  _write('tib.json', {
    'chapters': [
      for (final c in chapters)
        {
          'id': 'tib-${_pad(int.parse(c['number'] as String), 2)}',
          'number': c['number'],
          'title': c['title'],
          'pages': c['pages'],
        },
    ],
  });
}

Row _fields(Row row) {
  String? text(String key) {
    final value = (row[key] as String).trim();
    return value.isEmpty ? null : value;
  }

  final source = text('reference');
  final isQuran = source != null && RegExp(r'^(سورة |\[آية )').hasMatch(source);
  return {
    'text': row['zekr'],
    if (isQuran) 'type': 'quran',
    'repeat': int.parse(ArabicText.normalize(row['count'] as String)),
    if (text('description') case final virtue?) 'virtue': virtue,
    if (source != null) 'source': source,
  };
}

String _cleanTitle(String title) {
  var result = title;
  for (final fixes in const [_presentationForms, _titleFixes]) {
    fixes.forEach((from, to) => result = result.replaceAll(from, to));
  }
  if (RegExp('[\uFB50-\uFDCF\uFE70-\uFEFC]').hasMatch(result)) {
    throw StateError('Unmapped presentation form in title: $title');
  }
  return result.trim();
}

List<String> _sameWords(List<Row> adhkar) {
  final groups = <String, List<Row>>{};
  for (final d in adhkar) {
    groups
        .putIfAbsent(ArabicText.normalize(d['text'] as String), () => [])
        .add(d);
  }
  return [
    for (final g in groups.values)
      if (g.length > 1)
        '${g.map((d) => '`${d['id']}`').join('، ')}: ${_excerpt(g.first)}',
  ];
}

List<String> _similar(List<Row> adhkar) {
  final words = [
    for (final d in adhkar)
      ArabicText.normalize(d['text'] as String).split(' ').toSet()
  ];
  return [
    for (var i = 0; i < adhkar.length; i++)
      for (var j = i + 1; j < adhkar.length; j++)
        if (words[i].intersection(words[j]).length /
                words[i].union(words[j]).length
            case final ratio when ratio >= .8 && ratio < 1)
          '`${adhkar[i]['id']}`، `${adhkar[j]['id']}` '
              '(${(ratio * 100).round()}%): ${_excerpt(adhkar[i])}',
  ];
}

void _flag(List<Row> adhkar, String title, RegExp pattern,
    {bool normalized = false, String Function(Row)? note}) {
  _section(title, [
    for (final d in adhkar)
      if (pattern.hasMatch(normalized
          ? ArabicText.normalize(d['text'] as String)
          : d['text'] as String))
        '`${d['id']}`${note == null ? '' : ' (${note(d)})'}: ${_excerpt(d)}',
  ]);
}

String _excerpt(Row d) {
  final text = (d['text'] as String).replaceAll('\n', ' ');
  return text.length <= 70 ? text : '${text.substring(0, 70)}…';
}

void _section(String title, List<String> lines) {
  _report.writeln('## $title (${lines.length})\n');
  for (final line in lines) {
    _report.writeln('- $line');
  }
  _report.writeln();
}

String _pad(int n, [int width = 3]) => '$n'.padLeft(width, '0');

Object? _read(String name) =>
    jsonDecode(File('$_source/$name').readAsStringSync());

List<Row> _readList(String name) => (_read(name) as List).cast<Row>();

void _write(String name, Object data) => File('$_output/$name')
    .writeAsStringSync('${const JsonEncoder.withIndent(' ').convert(data)}\n');
