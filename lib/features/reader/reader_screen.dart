import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../core/text/local_text.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_widgets.dart';
import '../../core/widgets/kufi_logo.dart';
import '../../data/content/content_repository.dart';
import '../../data/storage/favorites_repository.dart';
import '../../data/storage/progress_repository.dart';
import '../../data/storage/settings_repository.dart';
import '../../data/storage/wird_repository.dart';
import '../../presentation/controllers/azkary_controller.dart';
import '../favorites/favorites_controller.dart';
import 'counter_panel.dart';
import 'reader_controller.dart';
import 'reader_share.dart';
import 'reading_collections.dart';
import 'reading_session.dart';
import 'stack_view.dart';

/// `/reader?id=cat-001&start=hisn-003`
class ReaderBinding extends Bindings {
  @override
  void dependencies() {
    final collection = ReadingCollections(
      Get.find<ContentRepository>(),
      Get.find<FavoritesRepository>(),
      Get.find<WirdRepository>(),
    ).find(Get.parameters['id'] ?? '');
    if (collection == null || collection.items.isEmpty) return;
    Get.put(ReaderController(
      collection: collection,
      progress: Get.find<ProgressRepository>(),
      settings: Get.find<SettingsRepository>(),
      startId: Get.parameters['start'],
    ));
  }
}

class ReaderScreen extends StatelessWidget {
  const ReaderScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // معرّف قديم أو رابط خاطئ / A stale id or a wrong link
    if (!Get.isRegistered<ReaderController>()) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(child: Text('collectionMissing'.tr)),
      );
    }
    return GetBuilder<ReaderController>(
      builder: (c) => CallbackShortcuts(
        bindings: _shortcuts(context, c),
        child: Focus(
          autofocus: true,
          child: Scaffold(
            body: SafeArea(
              bottom: false,
              child: c.showDone
                  ? _DoneView(c)
                  : Column(
                      children: [
                        _Header(c),
                        _ProgressStrip(c),
                        Expanded(
                          child: switch (c.mode) {
                            ReaderMode.pages => _PagedView(c),
                            ReaderMode.stack => StackView(c),
                            ReaderMode.list => _ListView(c),
                          },
                        ),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }

  /// المسافة للعدّ والأسهم للتنقل / Space counts, arrows move
  Map<ShortcutActivator, VoidCallback> _shortcuts(
      BuildContext context, ReaderController c) {
    if (c.showDone) return const {};
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    return {
      const SingleActivator(LogicalKeyboardKey.space): c.tap,
      const SingleActivator(LogicalKeyboardKey.backspace): c.undo,
      const SingleActivator(LogicalKeyboardKey.arrowLeft):
          isRtl ? c.next : c.previous,
      const SingleActivator(LogicalKeyboardKey.arrowRight):
          isRtl ? c.previous : c.next,
    };
  }
}

class _Header extends StatelessWidget {
  const _Header(this.c);

  final ReaderController c;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: Gaps.m, vertical: 6),
        child: Row(
          children: [
            IconButton(
              tooltip: 'close'.tr,
              onPressed: () => Navigator.of(context).pop(),
              icon: const Icon(Icons.close),
            ),
            Expanded(
              child: Semantics(
                header: true,
                child: Text(
                  c.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: context.texts.labelLarge,
                ),
              ),
            ),
            IconButton(
              tooltip: 'displayOptions'.tr,
              onPressed: () => _showDisplaySheet(context, c),
              icon: const Icon(Icons.text_fields),
            ),
          ],
        ),
      );
}

Future<void> _showDisplaySheet(BuildContext context, ReaderController c) {
  final app = AzkaryController.instance;
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (sheet) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsetsDirectional.fromSTEB(
            Gaps.xl, Gaps.m, Gaps.m, Gaps.l),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SheetHeader('display'.tr),
            Obx(() => ListRow(
                  divider: false,
                  title: Text('textSize'.tr),
                  trailing: TextSizeStepper(
                    value: app.fontSizeAzkar.value,
                    label: localDigits(app.fontSizeAzkar.value.round()),
                    onChanged: app.saveAzkarFontSize,
                  ),
                )),
            const SizedBox(height: Gaps.s),
            GetBuilder<ReaderController>(
              builder: (c) => _ModeChoices(
                selected: c.mode,
                onChanged: c.setMode,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// طرق العرض الثلاث برسم يبين كل واحدة / The three layouts, each drawn
class _ModeChoices extends StatelessWidget {
  const _ModeChoices({required this.selected, required this.onChanged});

  static const Map<ReaderMode, (String, IconData)> _modes = {
    ReaderMode.pages: ('onePerPage', Icons.crop_portrait),
    ReaderMode.stack: ('asStack', Icons.layers_outlined),
    ReaderMode.list: ('asList', Icons.view_agenda_outlined),
  };

  final ReaderMode selected;
  final ValueChanged<ReaderMode> onChanged;

  @override
  Widget build(BuildContext context) {
    final buttons = [
      for (final MapEntry(key: mode, value: (label, icon)) in _modes.entries)
        _ModeButton(
          label: label.tr,
          icon: icon,
          selected: mode == selected,
          onTap: () => onChanged(mode),
        ),
    ];
    // تحت بعضها حين يكبر الخط / One under another when text is enlarged
    if (MediaQuery.textScalerOf(context).scale(15) > 20) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: Gaps.s,
        children: buttons,
      );
    }
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: Gaps.s,
        children: [for (final button in buttons) Expanded(child: button)],
      ),
    );
  }
}

class _ModeButton extends StatelessWidget {
  const _ModeButton({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      selected: selected,
      child: FilledButton(
        onPressed: onTap,
        style: FilledButton.styleFrom(
          backgroundColor: selected ? colors.accent : colors.background,
          foregroundColor: selected ? colors.onAccent : colors.text,
          padding:
              const EdgeInsets.symmetric(horizontal: Gaps.xs, vertical: Gaps.m),
          elevation: 0,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon),
            const SizedBox(height: Gaps.xs),
            Text(label, textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}

class _ProgressStrip extends StatelessWidget {
  const _ProgressStrip(this.c);

  final ReaderController c;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final session = c.session;
    final position = 'position'.trParams({
      'current': localDigits(session.index + 1),
      'total': localDigits(session.items.length),
    });
    return ContentWidth(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(Gaps.xl, Gaps.xs, Gaps.xl, Gaps.m),
        child: Row(
          children: [
            Expanded(
              child: ExcludeSemantics(
                child: Row(
                  children: [
                    for (var i = 0; i < session.items.length; i++)
                      Flexible(
                        child: Container(
                          constraints: const BoxConstraints(maxWidth: 12),
                          margin: EdgeInsetsDirectional.only(
                              end: session.items.length > 40 ? 1 : 3),
                          child: AspectRatio(
                            aspectRatio: 1,
                            child: ProgressSquare(
                              color: session.isDone(i)
                                  ? colors.accent
                                  : i == session.index
                                      ? colors.muted
                                      : colors.track,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: Gaps.l),
            Semantics(
              container: true,
              liveRegion: true,
              child: Text(position, style: context.texts.bodySmall),
            ),
          ],
        ),
      ),
    );
  }
}

/// نص الذكر بحجم المستخدم / The dhikr at the user's size
class DhikrText extends StatelessWidget {
  const DhikrText(this.item, {super.key});

  final ReadingItem item;

  @override
  Widget build(BuildContext context) => Obx(() {
        TextStyle style({required bool quranFont}) => ReadingFonts.style(
              size: AzkaryController.instance.fontSizeAzkar.value,
              color: context.colors.text,
              quranFont: quranFont,
            );
        return Text.rich(
          TextSpan(children: [
            if (item.lead case final lead?)
              TextSpan(text: '$lead\n', style: style(quranFont: false)),
            TextSpan(text: item.text, style: style(quranFont: item.quranFont)),
          ]),
          textDirection: TextDirection.rtl,
          textAlign: TextAlign.justify,
        );
      });
}

class _PagedView extends StatelessWidget {
  const _PagedView(this.c);

  final ReaderController c;

  @override
  Widget build(BuildContext context) {
    final session = c.session;
    final item = session.current;
    return LayoutBuilder(
      builder: (context, constraints) {
        // تتقلص مساحة العدّ على الشاشات القصيرة ليبقى النص مقروءاً
        // The counting area shrinks on short screens to keep the text readable
        final height = min(184.0, max(112.0, constraints.maxHeight * .26));
        return Column(
          children: [
            Expanded(
              child: PageView.builder(
                controller: c.pages,
                onPageChanged: c.onPageChanged,
                itemCount: session.items.length,
                itemBuilder: (_, i) => DhikrPage(session.items[i]),
              ),
            ),
            if (item.source != null || item.virtue != null) _InfoBar(item),
            ColoredBox(
              color: context.colors.surface,
              child: SafeArea(
                top: false,
                child: Column(
                  children: [
                    CounterPanel(
                      item: item,
                      count: session.count,
                      height: height,
                      onTap: c.tap,
                    ),
                    const Divider(),
                    ContentWidth(child: _Actions(c)),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class DhikrPage extends StatelessWidget {
  const DhikrPage(this.item, {super.key});

  final ReadingItem item;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(Gaps.xl, Gaps.m, Gaps.xl, Gaps.l),
          child: ConstrainedBox(
            constraints: BoxConstraints(
                minHeight: max(0, constraints.maxHeight - Gaps.m - Gaps.l)),
            child: Center(
              child: SizedBox(
                width: min(Gaps.maxContent, constraints.maxWidth - Gaps.xl * 2),
                child: DhikrText(item),
              ),
            ),
          ),
        ),
      );
}

class _InfoBar extends StatelessWidget {
  const _InfoBar(this.item);

  final ReadingItem item;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return ContentWidth(
      child: InkWell(
        onTap: () => showInfoSheet(context, item),
        child: Container(
          constraints: const BoxConstraints(minHeight: Gaps.touch),
          padding: const EdgeInsets.symmetric(horizontal: Gaps.xl),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  localDigits(item.source ?? ''),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.texts.bodySmall,
                ),
              ),
              const SizedBox(width: Gaps.l),
              Text(
                item.virtue == null ? 'source'.tr : 'virtue'.tr,
                style: context.texts.labelLarge!
                    .copyWith(fontSize: 13, color: colors.accent),
              ),
              Icon(Icons.keyboard_arrow_up, size: 18, color: colors.accent),
            ],
          ),
        ),
      ),
    );
  }
}

class _Actions extends StatelessWidget {
  const _Actions(this.c);

  final ReaderController c;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(Gaps.m, 6, Gaps.m, 6),
        child: Row(
          children: [
            Expanded(
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton.icon(
                  onPressed: c.session.canUndo ? c.undo : null,
                  icon: const Icon(Icons.undo),
                  label: Text('undo'.tr),
                ),
              ),
            ),
            FavoriteButton(c.session.current),
            ShareButton(c.session.current),
          ],
        ),
      );
}

class FavoriteButton extends StatelessWidget {
  const FavoriteButton(this.item, {super.key});

  final ReadingItem item;

  @override
  Widget build(BuildContext context) {
    final favorites = FavoritesController.instance;
    return Obx(() {
      final isFavorite = favorites.contains(item.id);
      return IconButton(
        key: ValueKey('favorite-${item.id}'),
        isSelected: isFavorite,
        tooltip: isFavorite ? 'removeFavorite'.tr : 'addFavorite'.tr,
        onPressed: () => favorites.toggle(item),
        color: isFavorite ? context.colors.accent : context.colors.text,
        icon: Icon(isFavorite ? Icons.favorite : Icons.favorite_border),
      );
    });
  }
}

class ShareButton extends StatelessWidget {
  const ShareButton(this.item, {super.key});

  final ReadingItem item;

  @override
  Widget build(BuildContext context) => IconButton(
        tooltip: 'shareDhikr'.tr,
        onPressed: () => showShareSheet(context, item),
        icon: const Icon(Icons.ios_share),
      );
}

/// كل الأذكار متتابعة لمن يفضّل التمرير / All adhkar in one scroll
class _ListView extends StatefulWidget {
  const _ListView(this.c);

  final ReaderController c;

  @override
  State<_ListView> createState() => _ListViewState();
}

class _ListViewState extends State<_ListView> {
  late final List<GlobalKey> _keys = [
    for (final _ in widget.c.session.items) GlobalKey(),
  ];
  late int _shown = widget.c.session.index;

  @override
  void initState() {
    super.initState();
    if (_shown > 0) _scrollTo(_shown, Duration.zero);
  }

  @override
  void didUpdateWidget(_ListView old) {
    super.didUpdateWidget(old);
    final index = widget.c.session.index;
    if (index == _shown) return;
    _shown = index;
    _scrollTo(index, ReaderController.pageDuration);
  }

  void _scrollTo(int index, Duration duration) =>
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final target = _keys[index].currentContext;
        if (target == null || !target.mounted) return;
        Scrollable.ensureVisible(target, duration: duration, alignment: .1);
      });

  @override
  Widget build(BuildContext context) {
    final c = widget.c;
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(Gaps.l, 0, Gaps.l,
          Gaps.xl + MediaQuery.viewPaddingOf(context).bottom),
      child: ContentWidth(
        child: Column(
          children: [
            for (final (i, item) in c.session.items.indexed)
              _DhikrCard(key: _keys[i], c: c, index: i, item: item),
          ],
        ),
      ),
    );
  }
}

class _DhikrCard extends StatelessWidget {
  const _DhikrCard({
    super.key,
    required this.c,
    required this.index,
    required this.item,
  });

  final ReaderController c;
  final int index;
  final ReadingItem item;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isDone = c.session.isDone(index);
    final count = c.session.countAt(index);
    final progress = 'position'.trParams({
      'current': localDigits(count),
      'total': localDigits(item.repeat),
    });
    return Container(
      margin: const EdgeInsets.only(bottom: Gaps.m),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, Gaps.l, 20, Gaps.m),
            child: DhikrText(item),
          ),
          const Divider(),
          Padding(
            padding:
                const EdgeInsets.symmetric(horizontal: Gaps.s, vertical: 6),
            child: Row(
              children: [
                Expanded(
                  child: Semantics(
                    button: true,
                    enabled: !isDone,
                    label: 'countAction'.tr,
                    value: progress,
                    onTap: () => c.tap(index),
                    excludeSemantics: true,
                    child: InkWell(
                      key: ValueKey('count-$index'),
                      onTap: () => c.tap(index),
                      child: Container(
                        constraints:
                            const BoxConstraints(minHeight: Gaps.touch),
                        padding: const EdgeInsets.symmetric(horizontal: Gaps.m),
                        child: Row(
                          children: [
                            ProgressSquare(
                              size: 16,
                              color: isDone ? colors.accent : colors.track,
                            ),
                            const SizedBox(width: Gaps.s),
                            Flexible(
                              child: Text(
                                isDone ? 'itemComplete'.tr : progress,
                                style: context.texts.labelLarge!.copyWith(
                                    color: isDone ? colors.accent : null),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                if (item.source != null || item.virtue != null)
                  IconButton(
                    tooltip: 'virtueAndSource'.tr,
                    onPressed: () => showInfoSheet(context, item),
                    icon: const Icon(Icons.info_outline),
                  ),
                FavoriteButton(item),
                ShareButton(item),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DoneView extends StatelessWidget {
  const _DoneView(this.c);

  final ReaderController c;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(Gaps.xl, Gaps.xl, Gaps.xl,
              Gaps.xl + MediaQuery.viewPaddingOf(context).bottom),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: max(
                  0,
                  constraints.maxHeight -
                      Gaps.xl * 2 -
                      MediaQuery.viewPaddingOf(context).bottom),
            ),
            child: ContentWidth(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 342),
                      child: const KufiLogo(progress: 1),
                    ),
                  ),
                  const SizedBox(height: Gaps.xxl),
                  Semantics(
                    header: true,
                    liveRegion: true,
                    child: Text(
                      'completed'.trParams({'title': c.title}),
                      style: context.texts.headlineMedium,
                    ),
                  ),
                  const SizedBox(height: Gaps.xs),
                  Text(
                    'completedHint'.tr,
                    style: context.texts.bodyLarge!
                        .copyWith(color: context.colors.muted),
                  ),
                  const SizedBox(height: Gaps.xxl),
                  FilledButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text('done'.tr),
                  ),
                  const SizedBox(height: Gaps.s),
                  // من أكمل الآن قد يتراجع، ومن عاد إلى مكتمل قد يعيده
                  // Just finished: may undo. Returning later: may read again
                  c.finishedNow
                      ? TextButton(
                          onPressed: c.undo, child: Text('undoLast'.tr))
                      : TextButton(
                          onPressed: c.restart, child: Text('readAgain'.tr)),
                ],
              ),
            ),
          ),
        ),
      );
}
