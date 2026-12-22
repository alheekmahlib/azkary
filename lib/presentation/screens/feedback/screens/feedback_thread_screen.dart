part of '../feedback.dart';

/// الملاحظات المرسلة وحالها / Sent feedback and its status
class FeedbackThreadScreen extends GetView<FeedbackController> {
  const FeedbackThreadScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text('my_feedback'.tr)),
        bottomNavigationBar: BottomAction(
          child: FilledButton(
            onPressed: () => showFeedbackSheet(context),
            child: Text('sendFeedback'.tr),
          ),
        ),
        body: ContentWidth(
          child: Obx(() {
            final threads = controller.threads;
            if (threads.isEmpty) {
              if (controller.isLoadingList.value) {
                return const Center(child: LoadingSquares());
              }
              // لديه ملاحظات لم تصل، فلا يُقال إنه لم يرسل شيئاً
              // Sent ones exist but did not load; don't claim there are none
              return controller.hasFeedback
                  ? MessageView(
                      title: 'loadFailed'.tr,
                      hint: 'checkConnection'.tr,
                      action: 'retry'.tr,
                      onAction: controller.loadAllThreads,
                    )
                  : MessageView(
                      title: 'no_feedback_yet'.tr,
                      hint: 'feedbackEmptyHint'.tr,
                    );
            }
            return RefreshIndicator(
              color: context.colors.accent,
              backgroundColor: context.colors.surface,
              onRefresh: controller.loadAllThreads,
              child: ListView.builder(
                padding:
                    const EdgeInsets.fromLTRB(Gaps.xl, 0, Gaps.xl, Gaps.xl),
                itemCount: threads.length,
                itemBuilder: (_, i) => _ThreadRow(
                  thread: threads[i],
                  onTap: () => _open(threads[i]),
                ),
              ),
            );
          }),
        ),
      );

  Future<void> _open(FeedbackThread thread) async {
    unawaited(controller.openConversation(thread.feedback.token));
    await Get.to<void>(() => const FeedbackConversationScreen());
    // قد يكون أضاف رداً / A reply may have been added
    await controller.loadAllThreads();
  }
}

class _ThreadRow extends StatelessWidget {
  const _ThreadRow({required this.thread, required this.onTap});

  final FeedbackThread thread;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final feedback = thread.feedback;
    final replies = thread.replies.where((r) => r.isAdmin).length;
    return ListRow(
      minHeight: 76,
      chevron: true,
      onTap: onTap,
      title: Text(
        feedback.message,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Text(
        [
          _statusLabel(feedback.status),
          if (_dateLabel(context, feedback.createdAt) case final date?) date,
          if (replies > 0) counted('reply', replies),
        ].join(' · '),
        style: context.texts.bodySmall,
      ),
    );
  }
}

String _statusLabel(String status) => switch (status) {
      'in_progress' => 'feedback_status_in_progress'.tr,
      'complete' => 'feedback_status_complete'.tr,
      _ => 'feedback_status_planned'.tr,
    };

String? _dateLabel(BuildContext context, String iso) {
  final date = DateTime.tryParse(iso)?.toLocal();
  if (date == null) return null;
  return localDigits(MaterialLocalizations.of(context).formatShortDate(date));
}
