import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/routes/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_widgets.dart';
import '../../data/content/content_repository.dart';
import '../../data/models/content_models.dart';
import '../../presentation/controllers/azkary_controller.dart';

/// فصول الطب النبوي / Chapters of the Prophetic medicine book
class TibScreen extends StatelessWidget {
  const TibScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text('propheticMedicine'.tr)),
        body: ContentWidth(
          child: ListView(
            padding: EdgeInsets.fromLTRB(Gaps.xl, 0, Gaps.xl,
                Gaps.xl + MediaQuery.viewPaddingOf(context).bottom),
            children: [
              for (final chapter in Get.find<ContentRepository>().tib)
                ListRow(
                  title: Text(
                    chapter.title,
                    textDirection: TextDirection.rtl,
                    style: ReadingFonts.style(
                        size: 18, color: context.colors.text),
                  ),
                  onTap: () => Get.toNamed(AppRoutes.tibChapter,
                      parameters: {'id': chapter.id}),
                ),
            ],
          ),
        ),
      );
}

class TibChapterScreen extends StatelessWidget {
  const TibChapterScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final id = Get.parameters['id'];
    final chapter =
        Get.find<ContentRepository>().tib.where((c) => c.id == id).firstOrNull;
    return Scaffold(
      appBar: AppBar(title: Text('propheticMedicine'.tr)),
      body: chapter == null
          ? Center(child: Text('collectionMissing'.tr))
          : ListView.builder(
              padding: EdgeInsets.fromLTRB(Gaps.xl, Gaps.s, Gaps.xl,
                  Gaps.xl + MediaQuery.viewPaddingOf(context).bottom),
              itemCount: chapter.pages.length,
              itemBuilder: (_, i) =>
                  ContentWidth(child: _PageText(chapter.pages[i])),
            ),
    );
  }
}

class _PageText extends StatelessWidget {
  const _PageText(this.page);

  final TibPage page;

  @override
  Widget build(BuildContext context) => Obx(() {
        final colors = context.colors;
        final size = AzkaryController.instance.fontSizeAzkar.value;
        Widget text(String value, double size, Color color) => Text(
              value,
              textDirection: TextDirection.rtl,
              style: ReadingFonts.style(size: size, color: color),
            );
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (page.title.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: Gaps.m),
                child: text(page.title, size + 2, colors.accent),
              ),
            text(page.text, size, colors.text),
            if (page.footnote.isNotEmpty) ...[
              const SizedBox(height: Gaps.m),
              text(page.footnote, (size - 6).clamp(16, 30), colors.muted),
            ],
            const SizedBox(height: Gaps.s),
            Text(
              'pageNumber'.trParams({'number': page.number}),
              textAlign: TextAlign.center,
              style: context.texts.bodySmall,
            ),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: Gaps.m),
              child: Divider(),
            ),
          ],
        );
      });
}
