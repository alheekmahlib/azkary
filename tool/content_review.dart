import 'dart:convert';
import 'dart:io';

/// ما يُعرض على المراجع، ولا يدخل التطبيق إلا بعد التأشير عليه
/// What the reviewer is shown; it ships only once ticked
///
/// البصمة تتبع النص، فإن تغيّر بعد اعتماده سقط الاعتماد وطُلب من جديد.
/// The hash follows the text, so editing an approved text voids its tick.
class ContentReview {
  ContentReview(this._file, {this.approveAll = false})
      : _ticks = _file.existsSync()
            ? {
                for (final m
                    in RegExp(r'^- \[[xX]\] `([^`]+)`', multiLine: true)
                        .allMatches(_file.readAsStringSync()))
                  m[1]!,
              }
            : {};

  final File _file;

  /// للتجربة على الجهاز فقط / For trying screens on a device only
  final bool approveAll;
  final Set<String> _ticks;
  final List<_Section> _sections = [];

  void section(String id, String title, String note) =>
      _sections.add(_Section(id, title, note));

  /// يضيف نصاً إلى آخر قسم / Adds a text to the latest section
  void add(String id, String text, [Map<String, String?> details = const {}]) =>
      _sections.last.items.add(_Item(id, text, {
        for (final MapEntry(:key, :value) in details.entries)
          if (value != null) key: value,
      }));

  bool isApproved(String id) {
    if (approveAll) return true;
    for (final s in _sections) {
      for (final item in s.items) {
        if (item.id == id) {
          return _ticks.contains(item.key) || _ticks.contains(s.key);
        }
      }
    }
    throw StateError('$id was never offered for review');
  }

  (int, int) get progress {
    final items = [for (final s in _sections) ...s.items];
    return (items.where((i) => isApproved(i.id)).length, items.length);
  }

  void write() {
    final out = StringBuffer()
      ..writeln('# مراجعة المحتوى الجديد\n')
      ..writeln('لا يظهر في التطبيق إلا ما أُشّر عليه هنا.\n')
      ..writeln('1. ضع `x` بين القوسين `[ ]` أمام ما تعتمده، أو أمام '
          '«القسم كله». لا تغيّر ما بين علامتي `` ` ``.')
      ..writeln('2. ما لا تعتمده اتركه كما هو.')
      ..writeln('3. شغّل `dart run tool/convert_content.dart`. '
          'إن تغيّر نص بعد اعتماده سقط اعتماده وحده.\n')
      ..writeln('سطر «القرينة» بحث آلي عن أقرب موضع للنص في الكتب التسعة '
          'ونسبة تطابق كلماته. هو معين على المراجعة وليس حكماً، '
          'وقد تختلف أرقام الأحاديث بين الطبعات.\n');
    String box(String key) => '- [${_ticks.contains(key) ? 'x' : ' '}] `$key`';
    for (final s in _sections) {
      out
        ..writeln('## ${s.title} (${s.items.length})\n')
        ..writeln('${s.note}\n')
        ..writeln('${box(s.key)} **القسم كله**\n');
      for (final item in s.items) {
        out.writeln('${box(item.key)} ${item.text.replaceAll('\n', ' ')}');
        item.details.forEach((label, value) =>
            out.writeln('  - $label: ${value.replaceAll('\n', ' ')}'));
      }
      out.writeln();
    }
    _file.writeAsStringSync('${out.toString().trimRight()}\n');
  }
}

class _Section {
  _Section(this.id, this.title, this.note);

  final String id;
  final String title;
  final String note;
  final List<_Item> items = [];

  String get key => 'section-$id@${_hash(items.map((i) => i.key).join())}';
}

class _Item {
  _Item(this.id, this.text, this.details);

  final String id;
  final String text;
  final Map<String, String> details;

  String get key => '$id@${_hash(jsonEncode([text, details]))}';
}

/// FNV-1a
String _hash(String text) {
  var hash = 0x811c9dc5;
  for (final byte in utf8.encode(text)) {
    hash = ((hash ^ byte) * 0x01000193) & 0xffffffff;
  }
  return hash.toRadixString(16).padLeft(8, '0');
}
