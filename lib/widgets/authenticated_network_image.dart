import 'dart:typed_data';

import 'package:daalsetu/widgets/media_url.dart';
import 'package:daalsetu/utils/app_preferences.dart';
import 'package:daalsetu/utils/media_cache.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class AuthenticatedNetworkImage extends StatefulWidget {
  const AuthenticatedNetworkImage({
    super.key,
    required this.url,
    this.height,
    this.width,
    this.fit = BoxFit.cover,
    required this.fallback,
    this.filterQuality = FilterQuality.medium,
  });

  final String url;
  final double? height;
  final double? width;
  final BoxFit fit;
  final Widget fallback;

  /// FilterQuality.high in the full-screen viewer, so a zoomed photo stays sharp.
  final FilterQuality filterQuality;

  @override
  State<AuthenticatedNetworkImage> createState() =>
      _AuthenticatedNetworkImageState();
}

class _AuthenticatedNetworkImageState extends State<AuthenticatedNetworkImage> {
  late Future<Uint8List?> _bytes;

  @override
  void initState() {
    super.initState();
    _bytes = _load();
  }

  @override
  void didUpdateWidget(AuthenticatedNetworkImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    // An offer photo is fetched once. Another file at the same link (a KYC paper) is read again, while the
    // old picture stays on screen.
    if (oldWidget.url != widget.url || !MediaCache.keeps(resolveMediaUri(widget.url))) _bytes = _load();
  }

  Future<Uint8List?> _load() async {
    final uri = resolveMediaUri(widget.url);
    try {
      final held = MediaCache.peek(uri);
      if (held != null) return held;
      final token = await AppPreferences.getAccessToken();
      final headers = token == null || token.isEmpty
          ? const <String, String>{}
          : {'Authorization': 'Bearer $token'};
      if (MediaCache.keeps(uri)) return await MediaCache.image(uri, headers);
      final response = await http.get(uri, headers: headers);
      if (response.statusCode == 200) return response.bodyBytes;
      debugPrint('Media image failed ${response.statusCode}: ${widget.url}');
    } catch (error) {
      debugPrint('Media image failed $error: ${widget.url}');
    }
    return null;
  }

  Widget _picture(Uint8List bytes) => Image.memory(
        bytes,
        height: widget.height,
        width: widget.width,
        fit: widget.fit,
        filterQuality: widget.filterQuality,
        gaplessPlayback: true,
        errorBuilder: (context, error, stackTrace) => widget.fallback,
      );

  @override
  Widget build(BuildContext context) {
    final held = MediaCache.peek(resolveMediaUri(widget.url));
    if (held != null) return _picture(held);
    return FutureBuilder<Uint8List?>(
      key: ValueKey(widget.url),
      future: _bytes,
      builder: (context, snapshot) {
        final bytes = snapshot.data;
        if (bytes != null) return _picture(bytes);
        if (snapshot.connectionState != ConnectionState.done) {
          return SizedBox(
            height: widget.height,
            width: widget.width,
            child: const Center(child: CircularProgressIndicator(strokeWidth: 2)),
          );
        }
        return widget.fallback;
      },
    );
  }
}
