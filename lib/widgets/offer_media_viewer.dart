import 'package:daalsetu/services/product_services.dart';
import 'package:daalsetu/theme/app_theme.dart';
import 'package:daalsetu/utils/app_preferences.dart';
import 'package:daalsetu/utils/media_cache.dart';
import 'package:daalsetu/widgets/authenticated_network_image.dart';
import 'package:daalsetu/widgets/authenticated_video_player.dart';
import 'package:daalsetu/widgets/media_url.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:daalsetu/widgets/back_navigation.dart';
import 'package:video_player/video_player.dart';

/// Opening an offer's photo or video straight from its card.
///
/// * photos only  -> full-screen photo viewer (swipe, two-finger zoom)
/// * one video    -> full-screen video player with every control
/// * photos + video -> split screen showing both; tapping a half opens it full screen
/// * video thumbnails are shown in the video half when available
///
/// [followTheme]: in the light theme the gallery and the photos are light too (Admin Products). Everywhere else
/// they are black, and a full-screen video always is.
///
/// Returns false when the offer has no media, so the caller can open the details page instead.
bool openOfferMedia({
  required List<String> imageUrls,
  required List<String> videoUrls,
  List<String> videoThumbnailUrls = const [],
  String title = 'Offer media',
  int initialImage = 0,
  bool followTheme = false,
}) {
  final images = imageUrls.where((u) => u.trim().isNotEmpty).toList();
  final videos = <String>[];
  final videoThumbnails = <String>[];
  for (var i = 0; i < videoUrls.length; i++) {
    if (videoUrls[i].trim().isEmpty) continue;
    videos.add(videoUrls[i]);
    final thumb = videoThumbnailUrls.length > i ? videoThumbnailUrls[i] : '';
    videoThumbnails.add(thumb.trim().isNotEmpty ? thumb : '');
  }
  if (images.isEmpty && videos.isEmpty) return false;
  if (videos.isEmpty) {
    openOfferImagePage(images, initialIndex: initialImage, title: title, followTheme: followTheme);
  } else if (images.isEmpty && videos.length == 1) {
    openOfferVideoPage(videos.first, title: title);
  } else {
    Get.to<void>(() => OfferMediaSplitPage(
      title: title,
      imageUrls: images,
      videoUrls: videos,
      videoThumbnailUrls: videoThumbnails,
      followTheme: followTheme,
    ));
  }
  return true;
}

/// For cards that know only the first photo: loads the product's photos and videos, then opens them.
/// A small spinner shows while loading. Returns false (nothing opened) when there is no media or it
/// cannot be loaded, so the caller can open the details page instead.
Future<bool> openOfferMediaForProduct(int productId, {String title = 'Offer media'}) async {
  Get.dialog<void>(
    const Center(child: CircularProgressIndicator()),
    barrierDismissible: false,
    barrierColor: Colors.black38,
  );
  try {
    final product = await ProductService.getProductDetail(productId, silent: true);
    if (Get.isDialogOpen == true) Get.back<void>();
    final videoUrls = <String>[];
    final videoThumbUrls = <String>[];
    for (final v in product.videos) {
      if (v.videoUrl.trim().isEmpty) continue;
      videoUrls.add(v.videoUrl);
      videoThumbUrls.add(v.thumbnailUrl ?? '');
    }
    return openOfferMedia(
      imageUrls: product.images.map((i) => i.imageUrl).toList(),
      videoUrls: videoUrls,
      videoThumbnailUrls: videoThumbUrls,
      title: title,
    );
  } catch (_) {
    if (Get.isDialogOpen == true) Get.back<void>();
    return false;
  }
}

bool _isLight(BuildContext context, bool followTheme) =>
    followTheme && Theme.of(context).brightness == Brightness.light;

/// A header that stays readable on black (or on white when [light]), whatever colours the app theme gives AppBar.
PreferredSizeWidget _mediaHeader(String title, {bool light = false}) {
  final ink = light ? AppTheme.textPrimaryLight : Colors.white;
  return AppBar(
    backgroundColor: light ? Colors.white : Colors.black,
    foregroundColor: ink,
    surfaceTintColor: Colors.transparent,
    iconTheme: IconThemeData(color: ink),
    actionsIconTheme: IconThemeData(color: ink),
    titleTextStyle: TextStyle(color: ink, fontSize: 18, fontWeight: FontWeight.w600),
    systemOverlayStyle: light ? SystemUiOverlayStyle.dark : SystemUiOverlayStyle.light,
    // Always shown and readable: the page can be left from the top-left corner.
    leading: Builder(
      builder: (context) => IconButton(
        key: const Key('media-back-button'),
        tooltip: 'Back'.tr,
        icon: Icon(Icons.arrow_back_rounded, color: ink),
        onPressed: () => goBackOrHome(context),
      ),
    ),
    title: Text(title.tr,),
  );
}

/// Full-screen video page: all player controls, white title and back arrow on black.
void openOfferVideoPage(String url, {String title = 'Offer video'}) {
  Get.to<void>(
    () => OrientationBuilder(
      builder: (context, orientation) => Scaffold(
        backgroundColor: Colors.black,
        // Sideways the video needs the whole height, so the header is hidden.
        appBar: orientation == Orientation.landscape ? null : _mediaHeader(title),
        body: SafeArea(
          top: orientation == Orientation.landscape,
          child: AuthenticatedVideoPlayer(url: url, enableFullscreen: false, fullControls: true),
        ),
      ),
    ),
  );
}

/// Full-screen photo viewer: swipe between photos, two-finger zoom, double-tap to zoom in and out.
/// The photo is the original file (full resolution), drawn at high quality.
void openOfferImagePage(
  List<String> urls, {
  int initialIndex = 0,
  String title = 'Offer photos',
  bool followTheme = false,
}) {
  final photos = urls.where((u) => u.trim().isNotEmpty).toList();
  if (photos.isEmpty) return;
  Get.to<void>(() => _OfferImagePage(
    urls: photos,
    initialIndex: initialIndex,
    title: title,
    followTheme: followTheme,
  ));
}

/// Any photo in the app, opened large: the same full-screen viewer as offer photos.
void openImageViewer(String url, {String title = 'Photo', bool followTheme = false}) =>
    openOfferImagePage([url], title: title, followTheme: followTheme);

/// Makes a photo open full screen (zoomable) when tapped.
class TapToZoomImage extends StatelessWidget {
  const TapToZoomImage({super.key, required this.url, required this.child, this.title = 'Photo', this.gallery});

  final String url;
  final Widget child;
  final String title;

  /// All photos to swipe through (this one first if it is among them).
  final List<String>? gallery;

  @override
  Widget build(BuildContext context) {
    if (url.trim().isEmpty) return child;
    return Semantics(
      button: true,
      label: 'Open photo'.tr,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          final photos = gallery == null || gallery!.isEmpty ? [url] : gallery!;
          final index = photos.indexOf(url);
          openOfferImagePage(photos, initialIndex: index < 0 ? 0 : index, title: title);
        },
        child: child,
      ),
    );
  }
}

class _OfferImagePage extends StatefulWidget {
  const _OfferImagePage({
    required this.urls,
    required this.initialIndex,
    required this.title,
    required this.followTheme,
  });

  final List<String> urls;
  final int initialIndex;
  final String title;
  final bool followTheme;

  @override
  State<_OfferImagePage> createState() => _OfferImagePageState();
}

class _OfferImagePageState extends State<_OfferImagePage> {
  late final PageController _pages = PageController(initialPage: widget.initialIndex.clamp(0, widget.urls.length - 1));
  late int _index = widget.initialIndex.clamp(0, widget.urls.length - 1);
  final Map<int, TransformationController> _zoom = {};
  bool _zoomed = false;
  TapDownDetails? _doubleTap;

  /// Double tap: zoom 2.5x on the tapped point, or back to the whole photo.
  void _toggleZoom(int i) {
    final c = _controllerFor(i);
    if (c.value.getMaxScaleOnAxis() > 1.01) {
      c.value = Matrix4.identity();
      return;
    }
    final at = _doubleTap?.localPosition ?? Offset.zero;
    const scale = 2.5;
    c.value = Matrix4.identity()
      ..translateByDouble(-at.dx * (scale - 1), -at.dy * (scale - 1), 0, 1)
      ..scaleByDouble(scale, scale, 1, 1);
  }

  TransformationController _controllerFor(int i) {
    return _zoom.putIfAbsent(i, () {
      final c = TransformationController();
      c.addListener(() {
        final zoomed = c.value.getMaxScaleOnAxis() > 1.01;
        if (i == _index && zoomed != _zoomed && mounted) setState(() => _zoomed = zoomed);
      });
      return c;
    });
  }

  @override
  void dispose() {
    _pages.dispose();
    for (final c in _zoom.values) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final total = widget.urls.length;
    final light = _isLight(context, widget.followTheme);
    return Scaffold(
      backgroundColor: light ? AppTheme.bgLight : Colors.black,
      appBar: _mediaHeader(total > 1 ? '${widget.title.tr}  ${_index + 1} / $total' : widget.title, light: light),
      body: SafeArea(
        child: PageView.builder(
          key: const Key('offer-image-pages'),
          controller: _pages,
          // While zoomed in, a one-finger drag pans the photo instead of changing it.
          physics: _zoomed ? const NeverScrollableScrollPhysics() : null,
          itemCount: total,
          onPageChanged: (i) => setState(() {
            _index = i;
            _zoomed = false;
          }),
          itemBuilder: (context, i) => GestureDetector(
            onDoubleTapDown: (details) => _doubleTap = details,
            onDoubleTap: () => _toggleZoom(i),
            child: InteractiveViewer(
            key: Key('offer-image-zoom-$i'),
            transformationController: _controllerFor(i),
            minScale: 1,
            maxScale: 6,
            child: Center(
              child: AuthenticatedNetworkImage(
                url: widget.urls[i],
                width: MediaQuery.sizeOf(context).width,
                height: MediaQuery.sizeOf(context).height,
                fit: BoxFit.contain,
                filterQuality: FilterQuality.high,
                fallback: Center(
                  child: Icon(Icons.broken_image_outlined, size: 56, color: light ? Colors.black45 : Colors.white70),
                ),
              ),
            ),
          ),
          ),
        ),
      ),
    );
  }
}

/// Photos and videos side by side (top / bottom on a phone held upright, left / right when
/// sideways). Tap the photos or the video to open it full screen.
class OfferMediaSplitPage extends StatelessWidget {
  const OfferMediaSplitPage({
    super.key,
    required this.title,
    required this.imageUrls,
    required this.videoUrls,
    this.videoThumbnailUrls = const [],
    this.followTheme = false,
  });

  final String title;
  final List<String> imageUrls;
  final List<String> videoUrls;
  final List<String> videoThumbnailUrls;

  /// Light in the light theme; otherwise always black.
  final bool followTheme;

  @override
  Widget build(BuildContext context) {
    final hasImages = imageUrls.isNotEmpty;
    final hasVideos = videoUrls.isNotEmpty;
    final light = _isLight(context, followTheme);
    return Scaffold(
      backgroundColor: light ? AppTheme.bgLight : Colors.black,
      appBar: _mediaHeader(title, light: light),
      body: SafeArea(
        child: OrientationBuilder(
          builder: (context, orientation) {
            final panels = <Widget>[
              if (hasImages)
                Expanded(
                  child: _PhotoPanel(
                    key: const Key('offer-media-photos'),
                    urls: imageUrls,
                    title: title,
                    followTheme: followTheme,
                  ),
                ),
              if (hasImages && hasVideos) const SizedBox(width: 6, height: 6),
              if (hasVideos)
                Expanded(
                  child: _VideoPanel(
                    key: const Key('offer-media-video'),
                    urls: videoUrls,
                    thumbnailUrls: videoThumbnailUrls,
                    title: title,
                    light: light,
                  ),
                ),
            ];
            return Padding(
              padding: const EdgeInsets.all(6),
              child: orientation == Orientation.landscape ? Row(children: panels) : Column(children: panels),
            );
          },
        ),
      ),
    );
  }
}

class _PanelLabel extends StatelessWidget {
  const _PanelLabel(this.icon, this.text);

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.6), borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: Colors.white),
            const SizedBox(width: 4),
            Text(text, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }
}

class _PhotoPanel extends StatefulWidget {
  const _PhotoPanel({super.key, required this.urls, required this.title, required this.followTheme});

  final List<String> urls;
  final String title;
  final bool followTheme;

  @override
  State<_PhotoPanel> createState() => _PhotoPanelState();
}

class _PhotoPanelState extends State<_PhotoPanel> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final light = _isLight(context, widget.followTheme);
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: ColoredBox(
        color: light ? Colors.white : const Color(0xFF111111),
        child: Stack(
          fit: StackFit.expand,
          children: [
            PageView.builder(
              itemCount: widget.urls.length,
              onPageChanged: (i) => setState(() => _index = i),
              itemBuilder: (context, i) => GestureDetector(
                key: Key('offer-media-photo-$i'),
                behavior: HitTestBehavior.opaque,
                onTap: () => openOfferImagePage(
                  widget.urls,
                  initialIndex: i,
                  title: widget.title,
                  followTheme: widget.followTheme,
                ),
                child: AuthenticatedNetworkImage(
                  url: widget.urls[i],
                  fit: BoxFit.contain,
                  fallback: Center(
                    child: Icon(Icons.broken_image_outlined, size: 48, color: light ? Colors.black45 : Colors.white54),
                  ),
                ),
              ),
            ),
            Positioned(
              left: 8,
              top: 8,
              child: IgnorePointer(
                child: _PanelLabel(
                  Icons.photo_library_outlined,
                  widget.urls.length > 1 ? 'Photos @value / @count'.trParams({'value': '${_index + 1}', 'count': '${widget.urls.length}'}) : 'Photo'.tr,
                ),
              ),
            ),
            Positioned(
              right: 8,
              bottom: 8,
              child: IgnorePointer(child: _PanelLabel(Icons.open_in_full_rounded, 'Tap to open'.tr)),
            ),
          ],
        ),
      ),
    );
  }
}

class _VideoPanel extends StatefulWidget {
  const _VideoPanel({
    super.key,
    required this.urls,
    this.thumbnailUrls = const [],
    required this.title,
    required this.light,
  });

  final List<String> urls;
  final List<String> thumbnailUrls;
  final String title;
  final bool light;

  @override
  State<_VideoPanel> createState() => _VideoPanelState();
}

class _VideoPanelState extends State<_VideoPanel> {
  int _index = 0;

  static const _videoGradient = LinearGradient(
    colors: [Color(0xFF1F2937), Color(0xFF0B0F19)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: ColoredBox(
        color: widget.light ? Colors.white : const Color(0xFF111111),
        child: Stack(
          fit: StackFit.expand,
          children: [
            PageView.builder(
              itemCount: widget.urls.length,
              onPageChanged: (i) => setState(() => _index = i),
              itemBuilder: (context, i) => GestureDetector(
                key: Key('offer-media-video-$i'),
                behavior: HitTestBehavior.opaque,
                onTap: () => openOfferVideoPage(widget.urls[i], title: widget.title),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    // Show the video's first frame as the thumbnail so the video half
                    // isn't blank. Falls back to a gradient while decoding.
                    _VideoThumbnailFrame(url: widget.urls[i], light: widget.light),
                    const Center(
                      child: CircleAvatar(
                        radius: 34,
                        backgroundColor: Colors.black54,
                        child: Icon(Icons.play_arrow_rounded, size: 46, color: Colors.white),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Positioned(
              left: 8,
              top: 8,
              child: IgnorePointer(
                child: _PanelLabel(
                  Icons.videocam_outlined,
                  widget.urls.length > 1 ? 'Video @value / @count'.trParams({'value': '${_index + 1}', 'count': '${widget.urls.length}'}) : 'Video'.tr,
                ),
              ),
            ),
            Positioned(
              right: 8,
              bottom: 8,
              child: IgnorePointer(child: _PanelLabel(Icons.play_circle_outline_rounded, 'Tap to play'.tr)),
            ),
          ],
        ),
      ),
    );
  }
}

/// Decodes and displays the first frame of an offer video as its preview thumbnail.
class _VideoThumbnailFrame extends StatefulWidget {
  const _VideoThumbnailFrame({required this.url, required this.light});

  final String url;
  final bool light;

  @override
  State<_VideoThumbnailFrame> createState() => _VideoThumbnailFrameState();
}

class _VideoThumbnailFrameState extends State<_VideoThumbnailFrame> {
  VideoPlayerController? _controller;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadFirstFrame();
  }

  @override
  void didUpdateWidget(covariant _VideoThumbnailFrame oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.url != widget.url) {
      _disposeController();
      _loadFirstFrame();
    }
  }

  void _disposeController() {
    final controller = _controller;
    _controller = null;
    controller?.dispose();
  }

  Future<void> _loadFirstFrame() async {
    if (mounted) setState(() => _loading = true);
    try {
      final token = await AppPreferences.getAccessToken();
      final uri = resolveMediaUri(widget.url);
      final controller = await MediaCache.videoController(uri, token);
      await controller.initialize();
      if (!mounted) {
        await controller.dispose();
        return;
      }
      await controller.setVolume(0);
      setState(() {
        _controller = controller;
        _loading = false;
      });
    } catch (error) {
      debugPrint('🎬 Video thumbnail preview failed: ${widget.url} ($error)');
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    _disposeController();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    final initialized = controller != null && controller.value.isInitialized;
    final videoSize = initialized ? controller.value.size : Size.zero;
    final aspectRatio = (videoSize.width > 0 && videoSize.height > 0)
        ? videoSize.width / videoSize.height
        : 16 / 9;

    return Stack(
      fit: StackFit.expand,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: widget.light
                  ? const [Color(0xFFF1F5F9), Color(0xFFE2E8F0)]
                  : const [Color(0xFF1F2937), Color(0xFF0B0F19)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
        ),
        if (initialized) ...[
          Center(
            child: AspectRatio(
              aspectRatio: aspectRatio,
              child: VideoPlayer(controller),
            ),
          ),
          ColoredBox(color: Colors.black.withValues(alpha: 0.22)),
        ],
        Center(
          child: Stack(
            alignment: Alignment.center,
            children: [
              const CircleAvatar(
                radius: 34,
                backgroundColor: Colors.black54,
                child: Icon(Icons.play_arrow_rounded, size: 46, color: Colors.white),
              ),
              if (_loading)
                const SizedBox(
                  width: 72,
                  height: 72,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white54,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
