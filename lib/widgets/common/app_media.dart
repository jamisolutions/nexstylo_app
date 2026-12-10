import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/media_url.dart';
import 'product_image.dart';

/// Renders an API media value as an image **or** a video, chosen by file
/// extension (see [mediaKindOf]). GIFs render as images.
///
/// Use for fields that may hold either (timeline banners, trending videos,
/// `product_video_url`). Plain image fields can keep using [ProductImage].
class AppMedia extends StatelessWidget {
  final dynamic value;
  final double? width;
  final double? height;
  final BoxFit fit;
  final String? fallbackAsset;

  /// Video only: start loading + playing immediately instead of on tap.
  /// Keep `false` in lists so videos are not all downloaded at once.
  final bool autoPlay;

  /// Video only: loop and mute (banner-style background video).
  final bool loop;
  final bool muted;

  const AppMedia({
    super.key,
    required this.value,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.fallbackAsset,
    this.autoPlay = false,
    this.loop = false,
    this.muted = false,
  });

  @override
  Widget build(BuildContext context) {
    switch (mediaKindOf(value)) {
      case MediaKind.video:
        final url = buildImageUrl(value);
        if (url.isEmpty) {
          return ProductImage(
            assetPath: '',
            width: width,
            height: height,
            fallbackAsset: fallbackAsset,
          );
        }
        return SizedBox(
          width: width,
          height: height,
          child: AppVideoPlayer(
            url: url,
            fit: fit,
            autoPlay: autoPlay,
            loop: loop,
            muted: muted,
            fallbackAsset: fallbackAsset,
          ),
        );
      case MediaKind.image:
      case MediaKind.none:
        return ProductImage.fromApi(
          value,
          width: width,
          height: height,
          fit: fit,
          fallbackAsset: fallbackAsset,
        );
    }
  }
}

/// Network video with lazy initialisation, loading indicator, tap to
/// play/pause and an error fallback. [url] must already be resolved.
class AppVideoPlayer extends StatefulWidget {
  final String url;
  final BoxFit fit;
  final bool autoPlay;
  final bool loop;
  final bool muted;
  final String? fallbackAsset;

  const AppVideoPlayer({
    super.key,
    required this.url,
    this.fit = BoxFit.cover,
    this.autoPlay = false,
    this.loop = false,
    this.muted = false,
    this.fallbackAsset,
  });

  @override
  State<AppVideoPlayer> createState() => _AppVideoPlayerState();
}

class _AppVideoPlayerState extends State<AppVideoPlayer> {
  VideoPlayerController? _controller;
  bool _loading = false;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    if (widget.autoPlay) _start();
  }

  @override
  void didUpdateWidget(AppVideoPlayer old) {
    super.didUpdateWidget(old);
    if (old.url != widget.url) {
      _disposeController();
      _failed = false;
      _loading = false;
      if (widget.autoPlay) _start();
    }
  }

  Future<void> _start() async {
    final uri = Uri.tryParse(widget.url);
    if (uri == null || !uri.hasAuthority) {
      setState(() => _failed = true);
      return;
    }
    final c = VideoPlayerController.networkUrl(uri);
    _controller = c;
    var wasPlaying = false;
    c.addListener(() {
      // Rebuild when playback stops/starts (e.g. video ended) for the icon.
      if (!mounted || _controller != c) return;
      if (c.value.isPlaying != wasPlaying) {
        wasPlaying = c.value.isPlaying;
        setState(() {});
      }
    });
    if (mounted) setState(() => _loading = true);
    try {
      await c.initialize();
      await c.setLooping(widget.loop);
      if (widget.muted) await c.setVolume(0);
      if (!mounted || _controller != c) return;
      await c.play();
      setState(() => _loading = false);
    } catch (_) {
      if (!mounted || _controller != c) return;
      setState(() {
        _loading = false;
        _failed = true;
      });
    }
  }

  void _toggle() {
    final c = _controller;
    if (c == null) {
      _start();
      return;
    }
    if (!c.value.isInitialized) return;
    setState(() => c.value.isPlaying ? c.pause() : c.play());
  }

  void _disposeController() {
    _controller?.dispose();
    _controller = null;
  }

  @override
  void dispose() {
    _disposeController();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_failed) {
      return Stack(
        fit: StackFit.expand,
        children: [
          ProductImage(assetPath: '', fallbackAsset: widget.fallbackAsset),
          const Center(
            child: Icon(
              Icons.videocam_off_outlined,
              color: AppColors.secondaryText,
              size: 32,
            ),
          ),
        ],
      );
    }

    final c = _controller;
    final ready = c != null && c.value.isInitialized;

    return GestureDetector(
      onTap: _toggle,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Container(color: Colors.black),
          if (ready)
            ClipRect(
              child: FittedBox(
                fit: widget.fit,
                child: SizedBox(
                  width: c.value.size.width,
                  height: c.value.size.height,
                  child: VideoPlayer(c),
                ),
              ),
            ),
          if (_loading)
            const Center(
              child: SizedBox(
                width: 28,
                height: 28,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              ),
            )
          else if (!ready || !c.value.isPlaying)
            const Center(
              child: Icon(
                Icons.play_circle_fill_rounded,
                color: Colors.white,
                size: 52,
              ),
            ),
        ],
      ),
    );
  }
}
