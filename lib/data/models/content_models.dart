/// ذكر واحد بمعرّف ثابت / One dhikr with a stable id
class Dhikr {
  const Dhikr({
    required this.id,
    required this.text,
    this.repeat = 1,
    this.isQuran = false,
    this.virtue,
    this.source,
    this.grading,
    this.uthmani,
    this.lead,
  });

  factory Dhikr.fromJson(Map<String, dynamic> json) => Dhikr(
        id: json['id'] as String,
        text: json['text'] as String,
        repeat: json['repeat'] as int,
        isQuran: json['type'] == 'quran',
        virtue: json['virtue'] as String?,
        source: json['source'] as String?,
        grading: json['grading'] as String?,
        uthmani: json['uthmani'] as String?,
        lead: json['lead'] as String?,
      );

  final String id;
  final String text;
  final int repeat;
  final bool isQuran;
  final String? virtue;
  final String? source;

  /// التخريج والحكم على الحديث / Where the hadith is reported and its grade
  final String? grading;

  /// النص بالرسم العثماني إن كان قرآناً / Uthmani text when it is Quran
  final String? uthmani;

  /// ما يُقال قبل الآية كالاستعاذة / Said before the ayah, like the isti'adhah
  final String? lead;

  /// الذكر كما يرد في باب بعينه، وقد يختلف فيه التكرار أو الفضل أو المصدر
  /// The dhikr as one category lists it: repeat, virtue or source may differ
  Dhikr inCategory(Map<String, dynamic> entry) => Dhikr(
        id: id,
        text: text,
        repeat: entry['repeat'] as int? ?? repeat,
        isQuran: isQuran,
        virtue: entry['virtue'] as String? ?? virtue,
        source: entry['source'] as String? ?? source,
        grading: entry['grading'] as String? ?? grading,
        uthmani: uthmani,
        lead: lead,
      );
}

class DhikrGroup {
  const DhikrGroup({required this.id, required this.title});

  final String id;
  final String title;
}

class DhikrCategory {
  const DhikrCategory({
    required this.id,
    required this.title,
    required this.groupId,
    required this.adhkar,
  });

  final String id;
  final String title;
  final String groupId;
  final List<Dhikr> adhkar;
}

class QuranDua {
  const QuranDua({
    required this.id,
    required this.ayahs,
    required this.original,
    String? corrected,
  }) : text = corrected ?? original;

  final String id;

  /// رقم الآية أو مداها، مثل `26-27` / Ayah number or range, e.g. `26-27`
  final String ayahs;
  final String text;

  /// كما نُشر في 1.0.13، لمطابقة المفضلة القديمة
  /// As published in 1.0.13, to match old favourites
  final String original;
}

/// رف من أبواب خارج الحصن، كالرقية / Categories outside Hisn, like the ruqyah
class DhikrShelf {
  const DhikrShelf({
    required this.id,
    required this.title,
    required this.categories,
  });

  final String id;
  final String title;
  final List<DhikrCategory> categories;
}

class SurahDuas {
  const SurahDuas({
    required this.number,
    required this.name,
    required this.duas,
  });

  final int number;
  final String name;
  final List<QuranDua> duas;
}

/// فصل من كتاب الطب النبوي / A chapter of the Prophetic medicine book
class TibChapter {
  const TibChapter(
      {required this.id, required this.title, required this.pages});

  final String id;
  final String title;
  final List<TibPage> pages;
}

class TibPage {
  const TibPage({
    required this.number,
    required this.title,
    required this.text,
    required this.footnote,
  });

  /// رقم الصفحة في الكتاب المطبوع / Page number in the printed book
  final String number;
  final String title;
  final String text;
  final String footnote;
}
