part of '../feedback.dart';

/// ملاحظة واحدة وردودها / One feedback with its replies
class FeedbackConversationScreen extends StatelessWidget {
  const FeedbackConversationScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = FeedbackController.instance;
    return Scaffold(
      appBar: AppBar(title: Text('feedback'.tr)),
      body: Obx(() {
        final thread = c.openThread.value;
        if (thread == null) {
          return c.isLoadingThread.value
              ? const Center(child: LoadingSquares())
              : ContentWidth(
                  child: MessageView(
                    title: 'loadFailed'.tr,
                    hint: 'checkConnection'.tr,
                    action: 'retry'.tr,
                    onAction: c.reopenConversation,
                  ),
                );
        }
        final feedback = thread.feedback;
        return Column(
          children: [
            Expanded(
              child: ContentWidth(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(
                      Gaps.xl, Gaps.s, Gaps.xl, Gaps.l),
                  children: [
                    Text(_statusLabel(feedback.status),
                        style: context.texts.bodySmall),
                    _Message(
                      body: feedback.message,
                      createdAt: feedback.createdAt,
                      mediaUrls: feedback.mediaUrls,
                      isAdmin: false,
                    ),
                    for (final reply in thread.replies)
                      _Message(
                        body: reply.body,
                        createdAt: reply.createdAt,
                        mediaUrls: reply.mediaUrls,
                        isAdmin: reply.isAdmin,
                      ),
                  ],
                ),
              ),
            ),
            const _ReplyBar(),
          ],
        );
      }),
    );
  }
}

/// رسالة، ورسائل المشرف وحدها على سطح مرتفع
/// A message; only the admin's sit on a raised surface
class _Message extends StatelessWidget {
  const _Message({
    required this.body,
    required this.createdAt,
    required this.mediaUrls,
    required this.isAdmin,
  });

  final String body;
  final String createdAt;
  final List<String> mediaUrls;
  final bool isAdmin;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      margin: const EdgeInsets.only(top: Gaps.m),
      padding: const EdgeInsets.all(Gaps.l),
      decoration: BoxDecoration(
        color: isAdmin ? colors.surface : null,
        border: isAdmin ? null : Border.all(color: colors.line),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            [
              (isAdmin ? 'feedback_admin_role' : 'feedback_you_role').tr,
              if (_dateLabel(context, createdAt) case final date?) date,
            ].join(' · '),
            style: context.texts.bodySmall!
                .copyWith(color: isAdmin ? colors.accent : null),
          ),
          if (body.isNotEmpty) ...[
            const SizedBox(height: Gaps.xs),
            SelectableText(body, style: context.texts.bodyLarge),
          ],
          if (mediaUrls.isNotEmpty) ...[
            const SizedBox(height: Gaps.m),
            FeedbackMediaGallery(urls: mediaUrls),
          ],
        ],
      ),
    );
  }
}

class _ReplyBar extends StatefulWidget {
  const _ReplyBar();

  @override
  State<_ReplyBar> createState() => _ReplyBarState();
}

class _ReplyBarState extends State<_ReplyBar> {
  final TextEditingController _field = TextEditingController();

  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_field.text.trim().isEmpty) return;
    final messenger = ScaffoldMessenger.of(context);
    final result = await FeedbackController.instance.sendReply(_field.text);
    if (!mounted) return;
    result.fold(
      (_) => messenger
          .showSnackBar(SnackBar(content: Text('feedback_sent_error'.tr))),
      (_) => _field.clear(),
    );
  }

  @override
  Widget build(BuildContext context) => SafeArea(
        top: false,
        child: ContentWidth.shrink(
          child: Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(
                Gaps.xl, Gaps.s, Gaps.m, Gaps.s),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: TextField(
                    controller: _field,
                    minLines: 1,
                    maxLines: 4,
                    style: context.texts.bodyLarge,
                    cursorColor: context.colors.accent,
                    decoration: fieldDecoration(context,
                        hint: 'feedback_reply_hint'.tr),
                  ),
                ),
                Obx(() => FeedbackController.instance.isReplying.value
                    ? const SizedBox(
                        width: 72,
                        height: 56,
                        child: Center(child: LoadingSquares()),
                      )
                    : SizedBox(
                        height: 56,
                        child: IconButton(
                          tooltip: 'sendReply'.tr,
                          color: context.colors.accent,
                          onPressed: _send,
                          icon: const Icon(Icons.send),
                        ),
                      )),
              ],
            ),
          ),
        ),
      );
}
