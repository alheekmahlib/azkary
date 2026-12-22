part of '../local_notification.dart';

/// إعلانات مكتبة الحكمة / Al Heekmah Library's announcements
class AnnouncementsScreen extends StatefulWidget {
  const AnnouncementsScreen({super.key});

  @override
  State<AnnouncementsScreen> createState() => _AnnouncementsScreenState();
}

class _AnnouncementsScreenState extends State<AnnouncementsScreen> {
  final _posts = LocalNotificationsController.instance;
  int? _open;

  void _toggle(PostModel post) {
    setState(() => _open = _open == post.id ? null : post.id);
    _posts.markNotificationAsRead(post.id);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text('announcements'.tr)),
        body: ContentWidth(
          child: Obx(() {
            final posts = _posts.postsList.reversed
                .where((p) => p.appName == 'azkary')
                .toList();
            if (posts.isEmpty) {
              return MessageView(
                title: 'noAnnouncements'.tr,
                hint: 'noAnnouncementsHint'.tr,
              );
            }
            return ListView.builder(
              padding: EdgeInsets.fromLTRB(Gaps.xl, 0, Gaps.xl,
                  Gaps.xl + MediaQuery.viewPaddingOf(context).bottom),
              itemCount: posts.length,
              itemBuilder: (_, i) => _PostRow(
                post: posts[i],
                isOpen: _open == posts[i].id,
                onTap: () => _toggle(posts[i]),
              ),
            );
          }),
        ),
      );
}

class _PostRow extends StatelessWidget {
  const _PostRow({
    required this.post,
    required this.isOpen,
    required this.onTap,
  });

  final PostModel post;
  final bool isOpen;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    Widget media(Widget child) => Padding(
          padding: const EdgeInsets.only(top: Gaps.m),
          child:
              ClipRRect(borderRadius: BorderRadius.circular(8), child: child),
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          expanded: isOpen,
          child: ListRow(
            divider: !isOpen,
            onTap: onTap,
            title: Row(
              children: [
                // مربع ممتلئ لما لم يُقرأ / A filled square marks unread
                Semantics(
                  label: post.opened ? null : 'unread'.tr,
                  child: Container(
                    width: 9,
                    height: 9,
                    color: post.opened ? colors.track : colors.accent,
                  ),
                ),
                const SizedBox(width: Gaps.m),
                Expanded(
                  child: Text(
                    post.title,
                    style: post.opened
                        ? context.texts.bodyLarge
                        : context.texts.labelLarge,
                  ),
                ),
              ],
            ),
            trailing: Icon(
              isOpen ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down,
              color: colors.muted,
            ),
          ),
        ),
        if (isOpen)
          Container(
            margin: const EdgeInsets.only(bottom: Gaps.m),
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SelectableText(post.body, style: context.texts.bodyLarge),
                if (post.isLottie && post.lottie.isNotEmpty)
                  media(Lottie.network(
                    post.lottie,
                    animate: !reduceMotion,
                    errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                  )),
                if (post.isImage && post.image.isNotEmpty)
                  media(Image.network(
                    post.image,
                    errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                  )),
              ],
            ),
          ),
      ],
    );
  }
}
