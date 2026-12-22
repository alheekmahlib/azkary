/// تطبيع النص العربي للمقارنة والبحث، لا للعرض
/// Arabic text normalisation for comparing and searching, never for display
abstract final class ArabicText {
  static const Map<String, String> _letters = {
    'أ': 'ا', 'إ': 'ا', 'آ': 'ا', 'ٱ': 'ا', //
    'ى': 'ي', 'ئ': 'ي', 'ة': 'ه', 'ؤ': 'و', 'ء': '',
    'ﷺ': 'صلي الله عليه وسلم',
  };

  static String normalize(String text) => index(text).text;

  /// النص المطبّع مع موضع كل حرف منه في الأصل
  /// The normalised text with each character's position in the original
  ///
  /// [daggerAlef] يجعل الألف الخنجرية ألفاً، فيوافق الرسم العثماني الإملائي:
  /// ٱلۡعَٰلَمِينَ ← العالمين.
  /// Turns the dagger alef into an alef, so Uthmani matches modern spelling.
  static NormalizedText index(String text, {bool daggerAlef = false}) {
    final out = StringBuffer();
    final offsets = <int>[];
    var pendingSpace = false;
    for (var i = 0; i < text.length; i++) {
      final unit = text.codeUnitAt(i);
      final isDagger = daggerAlef && unit == 0x0670;
      if (_isIgnored(unit) && !isDagger) continue;
      final char = text[i];
      final mapped = isDagger
          ? 'ا'
          : unit >= 0x0660 && unit <= 0x0669
              ? '${unit - 0x0660}'
              : _letters[char] ?? char;
      if (mapped.isEmpty) continue;
      if (!_isWord(mapped.codeUnitAt(0))) {
        pendingSpace = out.isNotEmpty;
        continue;
      }
      if (pendingSpace) {
        out.write(' ');
        offsets.add(i);
        pendingSpace = false;
      }
      out.write(mapped);
      offsets.addAll(List.filled(mapped.length, i));
    }
    return NormalizedText(out.toString(), offsets);
  }

  /// أول كلمات الذكر دون تشكيل، ليُعرف بها / The dhikr's first words, bare
  ///
  /// تُتجاوز الاستعاذة والبسملة إن تلاهما نص.
  /// The isti'adhah and basmala are skipped when more text follows.
  static String opening(String text, {int words = 5}) {
    final lines = text.split('\n').where((l) => l.trim().isNotEmpty);
    final body = lines.firstWhere(
      (line) {
        final plain = normalize(line);
        return !plain.startsWith('اعوذ بالله من الشيطان') &&
            plain != 'بسم الله الرحمن الرحيم';
      },
      orElse: () => lines.firstOrNull ?? '',
    );
    final bare = String.fromCharCodes([
      for (final u in body.codeUnits)
        if (!_isIgnored(u)) u == 0x0671 ? 0x0627 : u,
    ]).replaceAll(RegExp(r'\([0-9]+\)|[^\u0621-\u064A ]'), ' ');
    return bare
        .split(' ')
        .where((word) => word.isNotEmpty)
        .take(words)
        .join(' ');
  }

  /// التشكيل والتطويل وعلامات الوقف والمحارف الخفية
  /// Diacritics, tatweel, Quranic marks and invisible characters
  static bool _isIgnored(int u) =>
      (u >= 0x0610 && u <= 0x061A) ||
      u == 0x0640 ||
      (u >= 0x064B && u <= 0x065F) ||
      u == 0x0670 ||
      (u >= 0x06D6 && u <= 0x06ED) ||
      (u >= 0x200B && u <= 0x200F) ||
      (u >= 0x202A && u <= 0x202E) ||
      (u >= 0x2060 && u <= 0x2069) ||
      u == 0xFEFF;

  static bool _isWord(int u) =>
      (u >= 0x0621 && u <= 0x064A) || (u >= 0x30 && u <= 0x39);
}

class NormalizedText {
  const NormalizedText(this.text, this._offsets);

  final String text;
  final List<int> _offsets;

  /// موضع العبارة المطبّعة في النص الأصلي / Original range of a phrase
  (int, int)? find(String phrase, String original) {
    if (phrase.isEmpty) return null;
    final at = text.indexOf(phrase);
    if (at < 0) return null;
    final end = at + phrase.length;
    // يمتد إلى ما بعد تشكيل آخر حرف / Runs past the last letter's diacritics
    return (
      _offsets[at],
      end < text.length
          ? text[end] == ' '
              ? _trimEnd(original, _offsets[end])
              : _offsets[end]
          : original.length,
    );
  }

  static int _trimEnd(String original, int end) {
    var e = end;
    while (e > 0 && original[e - 1].trim().isEmpty) {
      e--;
    }
    return e;
  }
}
