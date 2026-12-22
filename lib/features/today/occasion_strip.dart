import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/routes/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../data/content/content_repository.dart';
import '../../data/models/content_models.dart';
import 'hijri_controller.dart';
import 'occasions.dart';

/// مناسبة اليوم وأبوابها، ولا يظهر شيء في سائر الأيام
/// Today's occasion and its categories; nothing on ordinary days
class OccasionStrip extends StatelessWidget {
  const OccasionStrip({super.key});

  @override
  Widget build(BuildContext context) => Obx(() {
        final content = Get.find<ContentRepository>();
        final occasions = HijriController.instance.occasions;
        if (occasions.isEmpty) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.only(top: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (i, occasion) in occasions.indexed) ...[
                if (i > 0) const SizedBox(height: Gaps.s),
                _OccasionCard(occasion, occasion.categories(content)),
              ],
            ],
          ),
        );
      });
}

class _OccasionCard extends StatelessWidget {
  const _OccasionCard(this.occasion, this.categories);

  final Occasion occasion;
  final List<DhikrCategory> categories;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Material(
      color: colors.surface,
      borderRadius: BorderRadius.circular(8),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, Gaps.m, 20, 0),
            child: Semantics(
              header: true,
              child: Text(
                occasion.titleKey.tr,
                style: context.texts.bodySmall,
              ),
            ),
          ),
          for (final category in categories)
            InkWell(
              onTap: () => openReader(category.id),
              child: Semantics(
                button: true,
                child: Container(
                  constraints: const BoxConstraints(minHeight: Gaps.touch),
                  padding: const EdgeInsetsDirectional.fromSTEB(
                      20, Gaps.xs, Gaps.m, Gaps.xs),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(category.title,
                            style: context.texts.labelLarge),
                      ),
                      const SizedBox(width: Gaps.s),
                      Icon(Icons.chevron_right, color: colors.muted),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
