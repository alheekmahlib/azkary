import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/routes/app_routes.dart';
import '../../core/text/local_text.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_widgets.dart';
import '../../data/content/content_repository.dart';

/// أبواب رف واحد: الرقية أو الأدعية الجامعة / Categories of one shelf
class ShelfScreen extends StatelessWidget {
  const ShelfScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final shelf = Get.find<ContentRepository>().shelf(Get.parameters['id']);
    return Scaffold(
      appBar: AppBar(title: Text(shelf?.title ?? '')),
      body: shelf == null
          ? Center(child: Text('collectionMissing'.tr))
          : ContentWidth(
              child: ListView(
                padding: EdgeInsets.fromLTRB(Gaps.xl, 0, Gaps.xl,
                    Gaps.xl + MediaQuery.viewPaddingOf(context).bottom),
                children: [
                  for (final category in shelf.categories)
                    ListRow(
                      title: Text(category.title),
                      subtitle: Text(
                        counted('text', category.adhkar.length),
                        style: context.texts.bodySmall,
                      ),
                      onTap: () => openReader(category.id),
                    ),
                ],
              ),
            ),
    );
  }
}
