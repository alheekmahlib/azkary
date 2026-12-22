import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/routes/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_widgets.dart';
import '../../data/content/content_repository.dart';
import '../../data/storage/favorites_repository.dart';
import '../reader/reading_collections.dart';
import '../reader/reading_session.dart';
import 'favorites_controller.dart';

class FavoritesScreen extends GetView<FavoritesController> {
  const FavoritesScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text('favorites'.tr)),
        body: Obx(() {
          // القراءة من القائمة تربط الشاشة بتغيّرها
          // Reading the list subscribes the screen to its changes
          if (controller.all.isEmpty) return const _Empty();
          final items = ReadingCollections(
            Get.find<ContentRepository>(),
            Get.find<FavoritesRepository>(),
          ).favorites();
          return ContentWidth(
            child: ListView.builder(
              padding: EdgeInsetsDirectional.fromSTEB(Gaps.xl, 0, Gaps.m,
                  Gaps.xl + MediaQuery.viewPaddingOf(context).bottom),
              itemCount: items.length,
              itemBuilder: (context, i) => _FavoriteRow(items[i]),
            ),
          );
        }),
      );
}

class _FavoriteRow extends StatelessWidget {
  const _FavoriteRow(this.item);

  final ReadingItem item;

  void _remove(BuildContext context) {
    final favorites = FavoritesController.instance;
    final index = favorites.all.indexWhere((f) => f.key == item.id);
    if (index < 0) return;
    final removed = favorites.all[index];
    favorites.toggle(item);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text('favoriteRemoved'.tr),
        action: SnackBarAction(
          label: 'undo'.tr,
          onPressed: () => favorites.restore(index, removed),
        ),
      ));
  }

  @override
  Widget build(BuildContext context) => ListRow(
        onTap: () =>
            openReader(ReadingCollections.favoritesId, startId: item.id),
        title: Text(
          item.text.replaceAll('\n', ' '),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          textDirection: TextDirection.rtl,
          style: ReadingFonts.style(
            size: item.quranFont ? 16 : 18,
            color: context.colors.text,
            quranFont: item.quranFont,
          ),
        ),
        subtitle: item.origin == null
            ? null
            : Text(item.origin!, style: context.texts.bodySmall),
        trailing: IconButton(
          tooltip: 'removeFavorite'.tr,
          color: context.colors.accent,
          onPressed: () => _remove(context),
          icon: const Icon(Icons.favorite),
        ),
      );
}

class _Empty extends StatelessWidget {
  const _Empty();

  @override
  Widget build(BuildContext context) => Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(Gaps.xl),
          child: ContentWidth(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Icon(Icons.favorite_border,
                      size: 72, color: context.colors.accent),
                ),
                const SizedBox(height: Gaps.xl),
                Text('favoritesEmpty'.tr, style: context.texts.titleLarge),
                const SizedBox(height: Gaps.xs),
                Text(
                  'favoritesEmptyHint'.tr,
                  style: context.texts.bodyLarge!
                      .copyWith(color: context.colors.muted),
                ),
                const SizedBox(height: Gaps.xl),
                FilledButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text('browseAdhkar'.tr),
                ),
              ],
            ),
          ),
        ),
      );
}
