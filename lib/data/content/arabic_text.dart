/// تطبيع النص العربي للمقارنة والبحث، لا للعرض
/// Arabic text normalisation for comparing and searching, never for display
abstract final class ArabicText {
  static final RegExp _ignored = RegExp(
      '[\u0610-\u061A\u0640\u064B-\u065F\u0670\u06D6-\u06ED\u200B-\u200F\u202A-\u202E\u2060-\u2069\uFEFF]');
  static final RegExp _alef = RegExp('[أإآٱ]');
  static final RegExp _separators = RegExp('[^\u0621-\u064A0-9]+');
  static final RegExp _arabicDigit = RegExp('[٠-٩]');

  static String normalize(String text) => text
      .replaceAll('ﷺ', 'صلى الله عليه وسلم')
      .replaceAll(_ignored, '')
      .replaceAll(_alef, 'ا')
      .replaceAll('ى', 'ي')
      .replaceAll('ة', 'ه')
      .replaceAll('ؤ', 'و')
      .replaceAll('ئ', 'ي')
      .replaceAll('ء', '')
      .replaceAllMapped(
          _arabicDigit, (m) => '${m[0]!.codeUnitAt(0) - '٠'.codeUnitAt(0)}')
      .replaceAll(_separators, ' ')
      .trim();
}
