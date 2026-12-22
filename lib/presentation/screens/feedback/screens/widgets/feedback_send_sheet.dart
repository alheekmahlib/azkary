part of '../../feedback.dart';

Future<void> showFeedbackSheet(BuildContext context) async {
  final messenger = ScaffoldMessenger.of(context);
  final sent = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => const FeedbackSendSheet(),
  );
  if (sent != true) return;
  messenger.showSnackBar(SnackBar(content: Text('feedback_sent_success'.tr)));
  await FeedbackController.instance.loadAllThreads();
}

/// ملاحظة جديدة بنص ومرفقات وبريد اختياري
/// New feedback with text, attachments and an optional email
class FeedbackSendSheet extends StatefulWidget {
  const FeedbackSendSheet({super.key});

  @override
  State<FeedbackSendSheet> createState() => _FeedbackSendSheetState();
}

class _FeedbackSendSheetState extends State<FeedbackSendSheet> {
  static const int _maxLength = 8000;

  /// يظهر العدّ قرب النهاية وحدها / The counter shows only near the end
  static const int _countFrom = 7500;

  final FeedbackController _c = FeedbackController.instance;
  final TextEditingController _message = TextEditingController();
  final TextEditingController _email = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _message.dispose();
    _email.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _error = null);
    final result = await _c.submitFeedback(_message.text, email: _email.text);
    if (!mounted) return;
    result.fold(
      (_) => setState(() => _error = 'feedback_sent_error'),
      (_) => Navigator.pop(context, true),
    );
  }

  Future<void> _pick(Future<String?> Function() picker) async {
    final error = await picker();
    if (mounted) setState(() => _error = error);
  }

  @override
  Widget build(BuildContext context) {
    final field =
        fieldDecoration(context).copyWith(fillColor: context.colors.background);
    final remaining = _maxLength - _message.text.length;
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsetsDirectional.fromSTEB(Gaps.xl, Gaps.m, Gaps.m,
            Gaps.l + MediaQuery.viewInsetsOf(context).bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SheetHeader('sendFeedback'.tr),
            Padding(
              padding: const EdgeInsetsDirectional.only(end: Gaps.m),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('feedback_subtitle'.tr, style: context.texts.bodySmall),
                  const SizedBox(height: Gaps.m),
                  TextField(
                    controller: _message,
                    minLines: 5,
                    maxLines: 8,
                    maxLength: _maxLength,
                    onChanged: (_) => setState(() {}),
                    style: context.texts.bodyLarge,
                    cursorColor: context.colors.accent,
                    decoration:
                        field.copyWith(hintText: 'feedback_message_hint'.tr),
                  ),
                  if (_message.text.length > _countFrom)
                    Padding(
                      padding: const EdgeInsets.only(top: Gaps.xs),
                      child: Text(
                        '${localDigits(remaining)} '
                        '${'characters_remaining'.tr}',
                        style: context.texts.bodySmall,
                      ),
                    ),
                  const SizedBox(height: Gaps.s),
                  TextField(
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    style: context.texts.bodyLarge,
                    cursorColor: context.colors.accent,
                    decoration: field.copyWith(
                        hintText: 'feedback_contact_optional'.tr),
                  ),
                  const SizedBox(height: Gaps.s),
                  _attachments(),
                  if (_error case final error?)
                    Padding(
                      padding: const EdgeInsets.only(top: Gaps.s),
                      child: Semantics(
                        liveRegion: true,
                        child: Text(
                          error.tr,
                          style: TextStyle(
                              color: Theme.of(context).colorScheme.error),
                        ),
                      ),
                    ),
                  const SizedBox(height: Gaps.m),
                  _submitButton(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _submitButton() => Obx(() {
        if (_c.isSubmitting.value) {
          return SizedBox(
            height: 56,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const LoadingSquares(),
                if (_c.isUploading.value)
                  Text(
                    '${'feedback_uploading'.tr} '
                    '${localDigits((_c.uploadProgress.value * 100).toInt())}%',
                    style: context.texts.bodySmall,
                  ),
              ],
            ),
          );
        }
        return FilledButton(
          onPressed: _message.text.trim().isEmpty ? null : _submit,
          child: Text('send'.tr),
        );
      });

  Widget _attachments() => Obx(() {
        final files = _c.selectedFiles;
        final isFull = files.length >= FeedbackController.maxFiles;
        final locked = isFull || _c.isSubmitting.value;
        Widget button(
                IconData icon, String key, Future<String?> Function() pick) =>
            TextButton.icon(
              onPressed: locked ? null : () => _pick(pick),
              icon: Icon(icon, size: 20),
              label: Text(key.tr),
            );
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                button(Icons.image_outlined, 'feedback_pick_images',
                    _c.pickImages),
                button(Icons.videocam_outlined, 'feedback_pick_video',
                    _c.pickVideo),
                if (files.isNotEmpty)
                  Text(
                    localDigits(
                        '${files.length}/${FeedbackController.maxFiles}'),
                    style: context.texts.bodySmall,
                  ),
              ],
            ),
            if (files.isNotEmpty)
              Wrap(
                spacing: Gaps.s,
                runSpacing: Gaps.s,
                children: [
                  for (final (i, file) in files.indexed)
                    _Thumbnail(
                      file: file,
                      isVideo: _c.isVideoFile(file),
                      onRemove: () => _c.removeFileAt(i),
                    ),
                ],
              ),
          ],
        );
      });
}

class _Thumbnail extends StatelessWidget {
  const _Thumbnail({
    required this.file,
    required this.isVideo,
    required this.onRemove,
  });

  static const double _size = 88;

  final File file;
  final bool isVideo;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      width: _size,
      height: _size,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: colors.track,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          isVideo
              ? Icon(Icons.videocam_outlined, color: colors.text)
              : Image.file(file, fit: BoxFit.cover, cacheWidth: 264),
          Align(
            alignment: AlignmentDirectional.topEnd,
            child: IconButton(
              tooltip: 'removeAttachment'.tr,
              onPressed: onRemove,
              icon: ColoredBox(
                color: colors.surface,
                child: Icon(Icons.close, size: 20, color: colors.text),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
