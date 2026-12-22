part of '../../feedback.dart';

/// صور الرسالة وفيديوهاتها، وتُفتح بملء الشاشة
/// A message's pictures and videos, opening full screen
class FeedbackMediaGallery extends StatelessWidget {
  const FeedbackMediaGallery({super.key, required this.urls});

  static const double _size = 96;

  final List<String> urls;

  static bool _isVideo(String url) {
    final path = url.toLowerCase().split('?').first;
    return ['.mp4', '.webm', '.mov'].any(path.endsWith);
  }

  @override
  Widget build(BuildContext context) => Wrap(
        spacing: Gaps.s,
        runSpacing: Gaps.s,
        children: [for (final url in urls) _thumbnail(context, url)],
      );

  Widget _thumbnail(BuildContext context, String url) {
    final colors = context.colors;
    final isVideo = _isVideo(url);
    return Semantics(
      button: true,
      label: (isVideo ? 'openVideo' : 'openImage').tr,
      child: Material(
        color: colors.track,
        borderRadius: BorderRadius.circular(4),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
            builder: (_) => _FullScreenMedia(url: url, isVideo: isVideo),
          )),
          child: SizedBox.square(
            dimension: _size,
            child: isVideo
                ? Icon(Icons.play_arrow, size: 32, color: colors.text)
                : Image.network(
                    url,
                    fit: BoxFit.cover,
                    cacheWidth: 288,
                    errorBuilder: (_, __, ___) =>
                        Icon(Icons.image_outlined, color: colors.muted),
                  ),
          ),
        ),
      ),
    );
  }
}

class _FullScreenMedia extends StatelessWidget {
  const _FullScreenMedia({required this.url, required this.isVideo});

  final String url;
  final bool isVideo;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(),
        body: SafeArea(
          child: Center(
            child: isVideo
                ? _FeedbackVideoPlayer(url: url)
                : InteractiveViewer(
                    maxScale: 4,
                    child: Image.network(
                      url,
                      loadingBuilder: (_, child, progress) =>
                          progress == null ? child : const LoadingSquares(),
                      errorBuilder: (_, __, ___) => Text('loadFailed'.tr),
                    ),
                  ),
          ),
        ),
      );
}

class _FeedbackVideoPlayer extends StatefulWidget {
  const _FeedbackVideoPlayer({required this.url});

  final String url;

  @override
  State<_FeedbackVideoPlayer> createState() => _FeedbackVideoPlayerState();
}

class _FeedbackVideoPlayerState extends State<_FeedbackVideoPlayer> {
  late final VideoPlayerController _controller =
      VideoPlayerController.networkUrl(Uri.parse(widget.url));
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    try {
      await _controller.initialize();
      if (!mounted) return;
      await _controller.play();
    } catch (e) {
      log('Video failed: $e', name: 'FeedbackVideoPlayer');
      _failed = true;
    }
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _togglePlay() => setState(() =>
      _controller.value.isPlaying ? _controller.pause() : _controller.play());

  @override
  Widget build(BuildContext context) {
    if (_failed) return Text('loadFailed'.tr);
    if (!_controller.value.isInitialized) return const LoadingSquares();
    final isPlaying = _controller.value.isPlaying;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(
          child: AspectRatio(
            aspectRatio: _controller.value.aspectRatio,
            child: VideoPlayer(_controller),
          ),
        ),
        IconButton(
          tooltip: (isPlaying ? 'pause' : 'play').tr,
          onPressed: _togglePlay,
          icon: Icon(isPlaying ? Icons.pause : Icons.play_arrow),
        ),
      ],
    );
  }
}
