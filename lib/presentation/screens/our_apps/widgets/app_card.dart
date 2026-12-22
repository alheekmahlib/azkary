part of '../our_apps.dart';

class _AppCard extends StatelessWidget {
  const _AppCard({required this.app, required this.onLaunch});

  final OurAppInfo app;
  final ValueChanged<OurAppInfo> onLaunch;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final canDownload = app.dynamicLink.isNotEmpty;
    return Semantics(
      button: canDownload,
      child: Material(
        color: colors.surface,
        borderRadius: BorderRadius.circular(8),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: canDownload ? () => onLaunch(app) : null,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    if (app.appLogo.isNotEmpty) ...[
                      ExcludeSemantics(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: Image.network(
                            OurAppInfo.resolveImageUrl(app.appLogo),
                            width: 48,
                            height: 48,
                            cacheWidth: 144,
                            errorBuilder: (_, __, ___) =>
                                const SizedBox.square(dimension: 48),
                          ),
                        ),
                      ),
                      const SizedBox(width: Gaps.m),
                    ],
                    Expanded(
                      child:
                          Text(app.appTitle, style: context.texts.labelLarge),
                    ),
                  ],
                ),
                if (app.body.isNotEmpty) ...[
                  const SizedBox(height: Gaps.m),
                  Text(
                    app.body,
                    maxLines: 4,
                    overflow: TextOverflow.ellipsis,
                    style: context.texts.bodySmall,
                  ),
                ],
                if (canDownload) ...[
                  const SizedBox(height: Gaps.m),
                  Text(
                    'openInStore'.tr,
                    style: context.texts.labelLarge!
                        .copyWith(color: colors.accent),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
