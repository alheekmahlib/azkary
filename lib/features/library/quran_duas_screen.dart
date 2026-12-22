import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/routes/app_routes.dart';
import '../../core/text/local_text.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_widgets.dart';
import '../../data/content/content_repository.dart';
import '../reader/reading_collections.dart';

/// أدعية القرآن مرتبة بسورها / Duas of the Quran by surah
class QuranDuasScreen extends StatelessWidget {
  const QuranDuasScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text('quranDuas'.tr)),
        body: ContentWidth(
          child: ListView(
            padding: EdgeInsets.fromLTRB(Gaps.xl, 0, Gaps.xl,
                Gaps.xl + MediaQuery.viewPaddingOf(context).bottom),
            children: [
              for (final surah in Get.find<ContentRepository>().surahs)
                ListRow(
                  title: Text(surah.name),
                  trailing: Text(
                    counted('dua', surah.duas.length),
                    style: context.texts.bodySmall,
                  ),
                  onTap: () =>
                      openReader(ReadingCollections.surahId(surah.number)),
                ),
            ],
          ),
        ),
      );
}
