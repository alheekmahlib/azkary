import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/routes/app_routes.dart';
import '../../core/text/local_text.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_widgets.dart';
import '../../core/widgets/kufi_logo.dart';
import '../../data/content/content_search.dart';
import '../../data/models/content_models.dart';
import '../favorites/favorites_controller.dart';
import 'library_controller.dart';

class LibraryScreen extends GetView<LibraryController> {
  const LibraryScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          bottom: false,
          child: ContentWidth(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                      Gaps.xl, Gaps.l, Gaps.xl, Gaps.m),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Semantics(
                        header: true,
                        child: Text('tabLibrary'.tr,
                            style: context.texts.headlineMedium),
                      ),
                      const SizedBox(height: Gaps.m),
                      _SearchField(controller),
                    ],
                  ),
                ),
                Expanded(
                  child: Obx(() => controller.query.value.isEmpty
                      ? _Browse(controller)
                      : _Results(controller)),
                ),
              ],
            ),
          ),
        ),
      );
}

class _SearchField extends StatelessWidget {
  const _SearchField(this.c);

  final LibraryController c;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    OutlineInputBorder border(Color color) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(4),
          borderSide: BorderSide(color: color, width: 2),
        );
    return TextField(
      controller: c.field,
      focusNode: c.focus,
      onChanged: c.search,
      textInputAction: TextInputAction.search,
      style: context.texts.bodyLarge,
      cursorColor: colors.accent,
      decoration: InputDecoration(
        hintText: 'searchLabel'.tr,
        hintStyle: context.texts.bodyLarge!.copyWith(color: colors.muted),
        filled: true,
        fillColor: colors.surface,
        enabledBorder: border(Colors.transparent),
        focusedBorder: border(colors.accent),
        prefixIcon: Icon(Icons.search, color: colors.muted),
        suffixIcon: Obx(() => c.query.value.isEmpty
            ? const SizedBox.shrink()
            : IconButton(
                tooltip: 'clearSearch'.tr,
                onPressed: c.clear,
                icon: const Icon(Icons.close),
              )),
      ),
    );
  }
}

class _Browse extends StatelessWidget {
  const _Browse(this.c);

  final LibraryController c;

  @override
  Widget build(BuildContext context) {
    final content = c.content;
    final duas = content.surahs.fold(0, (sum, s) => sum + s.duas.length);
    final shelves = [
      _ShelfCard(
        title: 'quranDuas'.tr,
        detail: counted('dua', duas),
        onTap: () => Get.toNamed(AppRoutes.quranDuas),
      ),
      for (final shelf in content.shelves)
        _ShelfCard(
          title: shelf.title,
          detail: counted('category', shelf.categories.length),
          onTap: () =>
              Get.toNamed(AppRoutes.shelf, parameters: {'id': shelf.id}),
        ),
      _ShelfCard(
        title: 'propheticMedicine'.tr,
        detail: counted('chapter', content.tib.length),
        onTap: () => Get.toNamed(AppRoutes.tib),
      ),
    ];
    return ListView(
      key: const PageStorageKey('library'),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.fromLTRB(Gaps.xl, Gaps.xs, Gaps.xl, Gaps.xl),
      children: [
        Obx(() {
          final count = FavoritesController.instance.all.length;
          return _ShelfCard(
            title: 'favorites'.tr,
            detail: count == 0 ? 'favoritesNone'.tr : counted('dhikr', count),
            isPrimary: true,
            onTap: () => Get.toNamed(AppRoutes.favorites),
          );
        }),
        const SizedBox(height: Gaps.s),
        for (var i = 0; i < shelves.length; i += 2) ...[
          if (i > 0) const SizedBox(height: Gaps.s),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: shelves[i]),
                const SizedBox(width: Gaps.s),
                Expanded(
                  child: i + 1 < shelves.length
                      ? shelves[i + 1]
                      : const SizedBox.shrink(),
                ),
              ],
            ),
          ),
        ],
        SectionLabel('hisnHeading'.trParams(
            {'count': counted('category', content.categories.length)})),
        for (final group in content.groups)
          _GroupTile(
            c: c,
            group: group,
            categories: [
              for (final category in content.categories)
                if (category.groupId == group.id) category,
            ],
          ),
      ],
    );
  }
}

class _ShelfCard extends StatelessWidget {
  const _ShelfCard({
    required this.title,
    required this.detail,
    required this.onTap,
    this.isPrimary = false,
  });

  final String title;
  final String detail;
  final VoidCallback onTap;
  final bool isPrimary;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final foreground = isPrimary ? colors.onAccent : colors.text;
    return Material(
      color: isPrimary ? colors.accent : colors.surface,
      borderRadius: BorderRadius.circular(8),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Semantics(
          button: true,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 88),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                  horizontal: Gaps.l, vertical: Gaps.m),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(title,
                      style: context.texts.labelLarge!
                          .copyWith(color: foreground)),
                  const SizedBox(height: Gaps.xs),
                  Text(
                    detail,
                    style: context.texts.bodySmall!
                        .copyWith(color: isPrimary ? foreground : null),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _GroupTile extends StatelessWidget {
  const _GroupTile({
    required this.c,
    required this.group,
    required this.categories,
  });

  final LibraryController c;
  final DhikrGroup group;
  final List<DhikrCategory> categories;

  @override
  Widget build(BuildContext context) => Obx(() {
        final isOpen = c.openGroup.value == group.id;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              expanded: isOpen,
              button: true,
              child: ListRow(
                divider: !isOpen,
                onTap: () => c.toggleGroup(group.id),
                title: Text(
                  group.title,
                  style: isOpen
                      ? context.texts.labelLarge
                      : context.texts.bodyLarge,
                ),
                trailing: Row(
                  children: [
                    Text(
                      localDigits(categories.length),
                      style: context.texts.bodyLarge!
                          .copyWith(color: context.colors.muted),
                    ),
                    const SizedBox(width: Gaps.s),
                    Icon(
                      isOpen
                          ? Icons.keyboard_arrow_up
                          : Icons.keyboard_arrow_down,
                      color: context.colors.muted,
                    ),
                  ],
                ),
              ),
            ),
            if (isOpen)
              for (final category in categories)
                Padding(
                  padding: const EdgeInsets.only(bottom: 2),
                  child: Material(
                    color: context.colors.surface,
                    child: InkWell(
                      onTap: () => openReader(category.id),
                      child: Semantics(
                        button: true,
                        child: Container(
                          constraints:
                              const BoxConstraints(minHeight: Gaps.touch),
                          alignment: AlignmentDirectional.centerStart,
                          padding: const EdgeInsets.symmetric(
                              horizontal: Gaps.l, vertical: Gaps.s),
                          child: Text(category.title),
                        ),
                      ),
                    ),
                  ),
                ),
            if (isOpen) const SizedBox(height: Gaps.m),
          ],
        );
      });
}

class _Results extends StatelessWidget {
  const _Results(this.c);

  final LibraryController c;

  @override
  Widget build(BuildContext context) => Obx(() {
        if (c.isTooShort) {
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: Gaps.xl),
            child: Text('searchShort'.tr, style: context.texts.bodySmall),
          );
        }
        final hits = c.hits;
        if (hits.isEmpty) return _NoResults(c);
        return ListView.builder(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(Gaps.xl, 0, Gaps.xl, Gaps.xl),
          itemCount: hits.length + 1,
          itemBuilder: (_, i) => i == 0
              ? Semantics(
                  liveRegion: true,
                  child: Text(counted('result', hits.length),
                      style: context.texts.bodySmall),
                )
              : _HitRow(hits[i - 1]),
        );
      });
}

class _HitRow extends StatelessWidget {
  const _HitRow(this.hit);

  final SearchHit hit;

  @override
  Widget build(BuildContext context) => ListRow(
        onTap: () => openReader(hit.collectionId, startId: hit.itemId),
        title: HighlightedExcerpt(hit),
        subtitle: Text(
          hit.itemId == null ? 'categoryResult'.tr : hit.title,
          style: context.texts.bodySmall,
        ),
      );
}

/// مقتطف حول الكلمة المطابقة، والأصل كما هو بتشكيله
/// Excerpt around the match, in the original spelling
class HighlightedExcerpt extends StatelessWidget {
  const HighlightedExcerpt(this.hit, {super.key});

  static const int _before = 28;
  static const int _length = 120;

  final SearchHit hit;

  @override
  Widget build(BuildContext context) {
    final text = hit.text.replaceAll('\n', ' ');
    final (start, end) = hit.match ?? (0, 0);
    // يبدأ عند حد كلمة / Starts at a word boundary
    final from =
        start <= _before * 2 ? 0 : text.lastIndexOf(' ', start - _before) + 1;
    var to = text.length;
    if (to - from > _length) {
      final space = text.indexOf(' ', (from + _length).clamp(end, to));
      if (space > 0) to = space;
    }
    return Text.rich(
      TextSpan(children: [
        if (from > 0) const TextSpan(text: '… '),
        TextSpan(text: text.substring(from, start)),
        TextSpan(
          text: text.substring(start, end),
          style: TextStyle(backgroundColor: context.colors.track),
        ),
        TextSpan(text: text.substring(end, to)),
        if (to < text.length) const TextSpan(text: '…'),
      ]),
      maxLines: 3,
      overflow: TextOverflow.ellipsis,
      textDirection: TextDirection.rtl,
      style: hit.itemId == null
          ? context.texts.bodyLarge
          : TextStyle(
              fontFamily: hit.isQuran ? ReadingFonts.quran : ReadingFonts.dhikr,
              fontSize: 18,
              height: 1.8,
              color: context.colors.text,
            ),
    );
  }
}

class _NoResults extends StatelessWidget {
  const _NoResults(this.c);

  final LibraryController c;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
        padding: const EdgeInsets.all(Gaps.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: Gaps.xl),
            const SizedBox(width: 170, child: KufiLogo(progress: 0)),
            const SizedBox(height: Gaps.xl),
            Text(
              'noResults'.trParams({'query': c.query.value}),
              style: context.texts.titleLarge,
            ),
            const SizedBox(height: Gaps.xs),
            Text(
              'noResultsHint'.tr,
              style: context.texts.bodyLarge!
                  .copyWith(color: context.colors.muted),
            ),
            const SizedBox(height: Gaps.m),
            TextButton(onPressed: c.clear, child: Text('clearSearch'.tr)),
          ],
        ),
      );
}
