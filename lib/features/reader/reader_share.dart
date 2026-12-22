import 'dart:developer';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/text/local_text.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_widgets.dart';
import '../../core/widgets/share/ayah_to_images.dart';
import 'reading_session.dart';

/// نص الذكر كما يُشارك ويُنسخ / The dhikr as shared and copied
String shareableText(ReadingItem item) => [
      if (item.origin != null) item.origin!,
      item.text,
      if (item.virtue != null) item.virtue!,
      if (item.source != null) item.source!,
      if (item.repeat > 1) 'التكرار: ${item.repeat}',
    ].join('\n\n');

Future<void> showShareSheet(BuildContext context, ReadingItem item) {
  final messenger = ScaffoldMessenger.of(context);
  // موضع اللوحة على iPad / Popover anchor on iPad
  final box = context.findRenderObject() as RenderBox?;
  final origin = box == null || !box.hasSize
      ? null
      : box.localToGlobal(Offset.zero) & box.size;

  void failed(Object error) {
    log('Sharing failed: $error', name: 'ReaderShare');
    messenger.showSnackBar(SnackBar(content: Text('shareFailed'.tr)));
  }

  return showModalBottomSheet<void>(
    context: context,
    builder: (sheet) => SafeArea(
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(
            Gaps.xl, Gaps.m, Gaps.m, Gaps.l),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SheetHeader('shareDhikr'.tr),
            ListRow(
              title: Text('shareAsText'.tr),
              trailing: const Icon(Icons.notes),
              onTap: () async {
                Navigator.pop(sheet);
                try {
                  await SharePlus.instance.share(ShareParams(
                    text: shareableText(item),
                    sharePositionOrigin: origin,
                  ));
                } catch (e) {
                  failed(e);
                }
              },
            ),
            ListRow(
              title: Text('shareAsImage'.tr),
              trailing: const Icon(Icons.image_outlined),
              onTap: () async {
                Navigator.pop(sheet);
                try {
                  await shareDhikrImage(
                    text: item.text,
                    category: item.origin ?? '',
                    virtue: item.virtue ?? '',
                    count: item.repeat,
                    source: item.source ?? '',
                    origin: origin,
                  );
                } catch (e) {
                  failed(e);
                }
              },
            ),
            ListRow(
              divider: false,
              title: Text('copyText'.tr),
              trailing: const Icon(Icons.copy_outlined),
              onTap: () async {
                Navigator.pop(sheet);
                await Clipboard.setData(
                    ClipboardData(text: shareableText(item)));
                messenger.showSnackBar(SnackBar(content: Text('copied'.tr)));
              },
            ),
          ],
        ),
      ),
    ),
  );
}

/// لوحة الفضل والمصدر / Virtue and source sheet
Future<void> showInfoSheet(BuildContext context, ReadingItem item) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheet) => ConstrainedBox(
        constraints:
            BoxConstraints(maxHeight: MediaQuery.sizeOf(sheet).height * .8),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsetsDirectional.fromSTEB(
                Gaps.xl, Gaps.m, Gaps.m, Gaps.xl),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                SheetHeader(
                    item.virtue == null ? 'source'.tr : 'virtueAndSource'.tr),
                if (item.virtue case final virtue?)
                  _InfoBlock(label: 'virtue'.tr, text: virtue),
                if (item.source case final source?)
                  _InfoBlock(label: 'source'.tr, text: localDigits(source)),
              ],
            ),
          ),
        ),
      ),
    );

class _InfoBlock extends StatelessWidget {
  const _InfoBlock({required this.label, required this.text});

  final String label;
  final String text;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsetsDirectional.only(top: Gaps.m, end: Gaps.m),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            label,
            style: Theme.of(context)
                .textTheme
                .labelLarge!
                .copyWith(fontSize: 13, color: scheme.primary),
          ),
          const SizedBox(height: Gaps.xs),
          Text(
            text,
            textDirection: TextDirection.rtl,
            style: ReadingFonts.style(size: 18, color: scheme.onSurface),
          ),
        ],
      ),
    );
  }
}
