import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/text/local_text.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_widgets.dart';
import '../../data/content/content_repository.dart';
import '../../data/content/content_search.dart';
import '../../data/models/wird.dart';
import '../../data/storage/favorites_repository.dart';
import '../reader/reading_collections.dart';
import '../reader/reading_session.dart';

/// اختيار أذكار للورد من الأبواب أو بالبحث
/// Picks dhikrs for a wird from the categories or by searching
class DhikrPickerScreen extends StatefulWidget {
  const DhikrPickerScreen({super.key, required this.present});

  /// ما في الورد من قبل، فلا يُختار ثانية / Already in the wird
  final Set<String> present;

  @override
  State<DhikrPickerScreen> createState() => _DhikrPickerScreenState();
}

class _DhikrPickerScreenState extends State<DhikrPickerScreen> {
  final ContentRepository _content = Get.find<ContentRepository>();
  late final ReadingCollections _collections =
      ReadingCollections(_content, Get.find<FavoritesRepository>());
  late final ContentSearch _search = ContentSearch(_content);
  final TextEditingController _field = TextEditingController();

  final Map<String, WirdItem> _picked = {};
  ReadingCollection? _open;

  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  void _toggle(ReadingItem item) => setState(() {
        if (_picked.remove(item.id) == null) {
          _picked[item.id] = WirdItem(item.id,
              repeat: item.repeat, categoryId: item.categoryId);
        }
      });

  @override
  Widget build(BuildContext context) {
    final query = _field.text.trim();
    final open = query.isEmpty ? _open : null;
    return PopScope(
      // الرجوع من باب مفتوح يعود إلى الأبواب / Back closes an open category
      canPop: open == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) setState(() => _open = null);
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(open?.title ?? 'addDhikr'.tr),
          leading: IconButton(
            tooltip: (open == null ? 'close' : 'back').tr,
            onPressed: () => Navigator.of(context).maybePop(),
            icon: Icon(open == null ? Icons.close : Icons.arrow_back),
          ),
        ),
        bottomNavigationBar: _picked.isEmpty
            ? null
            : BottomAction(
                child: FilledButton(
                  onPressed: () =>
                      Navigator.pop(context, _picked.values.toList()),
                  child: Text('addPicked'
                      .trParams({'count': localDigits(_picked.length)})),
                ),
              ),
        body: ContentWidth(
          child: Column(
            children: [
              if (open == null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                      Gaps.xl, Gaps.s, Gaps.xl, Gaps.s),
                  child: TextField(
                    controller: _field,
                    onChanged: (_) => setState(() {}),
                    textInputAction: TextInputAction.search,
                    style: context.texts.bodyLarge,
                    cursorColor: context.colors.accent,
                    decoration: fieldDecoration(context, hint: 'searchLabel'.tr)
                        .copyWith(
                      prefixIcon:
                          Icon(Icons.search, color: context.colors.muted),
                    ),
                  ),
                ),
              Expanded(
                child: query.isNotEmpty
                    ? _items(_results(query), empty: _emptyText(query))
                    : open != null
                        ? _items(open.items)
                        : _browse(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _emptyText(String query) => query.length < ContentSearch.minLength
      ? 'searchShort'.tr
      : 'noResults'.trParams({'query': query});

  List<ReadingItem> _results(String query) {
    final items = <ReadingItem>[];
    for (final hit in _search.search(query)) {
      if (hit.itemId == null) continue;
      final item = _collections
          .find(hit.collectionId)
          ?.items
          .where((i) => i.id == hit.itemId)
          .firstOrNull;
      if (item != null) items.add(item);
    }
    return items;
  }

  Widget _browse() {
    final favorites = _collections.find(ReadingCollections.favoritesId)!;
    Widget row(ReadingCollection collection, String title) => ListRow(
          title: Text(title),
          value: localDigits(collection.items.length),
          chevron: true,
          onTap: () => setState(() => _open = collection),
        );
    return ListView(
      key: const PageStorageKey('picker'),
      padding: const EdgeInsets.fromLTRB(Gaps.xl, 0, Gaps.xl, Gaps.xl),
      children: [
        if (favorites.items.isNotEmpty)
          row(
            ReadingCollection(
              id: favorites.id,
              title: 'favorites'.tr,
              // المفضلة القديمة غير المطابقة لا معرّف لها في المحتوى
              // Unmatched old favourites have no id in the content
              items: [
                for (final item in favorites.items)
                  if (!item.id.startsWith('legacy-')) item,
              ],
            ),
            'favorites'.tr,
          ),
        for (final category in _content.allCategories)
          row(_collections.find(category.id)!, category.title),
        for (final surah in _content.surahs)
          if (_collections.find(ReadingCollections.surahId(surah.number))
              case final collection?)
            row(collection, collection.title),
      ],
    );
  }

  Widget _items(List<ReadingItem> items, {String empty = ''}) {
    if (items.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(Gaps.xl),
        child: Text(empty, style: context.texts.bodySmall),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(Gaps.xl, 0, Gaps.xl, Gaps.xl),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      itemCount: items.length,
      itemBuilder: (_, i) {
        final item = items[i];
        final isPresent = widget.present.contains(item.id);
        return _PickRow(
          item: item,
          isPresent: isPresent,
          isPicked: isPresent || _picked.containsKey(item.id),
          onTap: isPresent ? null : () => _toggle(item),
        );
      },
    );
  }
}

class _PickRow extends StatelessWidget {
  const _PickRow({
    required this.item,
    required this.isPresent,
    required this.isPicked,
    required this.onTap,
  });

  final ReadingItem item;
  final bool isPresent;
  final bool isPicked;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        checked: isPicked,
        enabled: !isPresent,
        child: ListRow(
          onTap: onTap,
          title: Row(
            children: [
              SquareMark(selected: isPicked),
              const SizedBox(width: Gaps.m),
              Expanded(
                child: Text(
                  item.text.replaceAll('\n', ' '),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textDirection: TextDirection.rtl,
                  style: ReadingFonts.style(
                    size: 18,
                    color:
                        isPresent ? context.colors.muted : context.colors.text,
                    quranFont: item.quranFont,
                  ),
                ),
              ),
            ],
          ),
          subtitle: Padding(
            padding: const EdgeInsetsDirectional.only(start: 32),
            child: Text(
              isPresent ? 'alreadyInWird'.tr : counted('times', item.repeat),
              style: context.texts.bodySmall,
            ),
          ),
        ),
      );
}
