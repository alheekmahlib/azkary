// تحويل محتوى الإصدار 1.0.13 إلى البنية الجديدة ذات المعرّفات الثابتة
// Converts the 1.0.13 content into the new structure with stable ids
//
//   dart run tool/convert_content.dart
//
// النصوص تُنقل حرفاً بحرف، وكل ما يحتاج تصحيحاً يُدرج في التقرير فقط.
// Texts are copied byte for byte; anything to correct is only reported.
import 'dart:convert';
import 'dart:io';

import 'package:azkary/data/content/arabic_text.dart';

const _source = 'tool/content_source';
const _output = 'assets/content';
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

/// محارف العرض الواردة في العناوين / Presentation forms found in titles
const _presentationForms = {
  'ﺗ': 'ت', 'ﻬ': 'ه', 'ﻟ': 'ل', 'ﻤ': 'م', 'ﺠ': 'ج', //
};

/// تصحيحات إملائية في العناوين وحدها / Spelling fixes, titles only
const _titleFixes = {'متزلا': 'منزلا'};

final _report = StringBuffer();

void main() {
  Directory(_output).createSync(recursive: true);
  _report.writeln('# تقرير تحويل المحتوى\n\n'
      'يولّده `dart run tool/convert_content.dart`. لم يُعدَّل أي نص شرعي؛ '
      'ما يلي للمراجعة البشرية.\n');
  final adhkar = _convertHisn();
  _convertQuranDuas();
  _convertRuqyah(adhkar);
  _convertTib();
  File(_reportPath).writeAsStringSync(_report.toString());
}

List<Row> _convertHisn() {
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

void _convertQuranDuas() {
  final surahs = (_read('quran_azkar.json') as Row)['surahs'] as List;
  _write('quran_duas.json', {
    'surahs': [
      for (final s in surahs)
        {
          'number': int.parse(s['surah'] as String),
          'name': s['name'],
          'duas': [
            for (final a in s['ayahs'] as List)
              {
                'id': 'quran-${s['surah']}-${a['ayahNumber']}',
                'ayahs': a['ayahNumber'],
                'text': a['ayah'],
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
          '`quran-${s['surah']}-${a['ayahNumber']}`: '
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

void _convertRuqyah(List<Row> adhkar) {
  final rows = _readList('rwqya.json');
  final known = {
    for (final d in adhkar)
      ArabicText.normalize(d['text'] as String): d['id'] as String,
  };
  final titles = {for (final r in rows) r['category'] as String}.toList();
  final items = [
    for (final (i, r) in rows.indexed)
      {'id': 'ruqyah-${_pad(i + 1, 2)}', ..._fields(r)},
  ];
  _write('ruqyah.json', {
    'categories': [
      for (final (i, title) in titles.indexed)
        {
          'id': 'ruqyah-cat-${i + 1}',
          'title': title,
          'entries': [
            for (final (j, r) in rows.indexed)
              if (r['category'] == title) {'dhikr': items[j]['id']},
          ],
        },
    ],
    'adhkar': items,
  });
  _section('الرقية: نصوص موجودة أيضاً في الحصن', [
    for (final d in items)
      if (known[ArabicText.normalize(d['text'] as String)] case final id?)
        '`${d['id']}` = `$id`',
  ]);
  _section('الرقية: آيات ينقصها رقم الآية الأخيرة', [
    for (final d in items)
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
