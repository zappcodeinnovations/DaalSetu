import 'package:daalsetu/widgets/media_url.dart';
import 'package:daalsetu/utils/app_preferences.dart';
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
  late final Future<String?> _token;

  @override
  void initState() {
    super.initState();
    _token = AppPreferences.getAccessToken();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<String?>(
      future: _token,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return SizedBox(
            height: widget.height,
            width: widget.width,
            child: const Center(
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          );
        }

        final token = snapshot.data;
        return FutureBuilder<http.Response>(
          future: http.get(
            resolveMediaUri(widget.url),
            headers: token == null || token.isEmpty
                ? const {}
                : {'Authorization': 'Bearer $token'},
          ),
          builder: (context, responseSnapshot) {
            if (responseSnapshot.connectionState != ConnectionState.done) {
              return SizedBox(
                height: widget.height,
                width: widget.width,
                child: const Center(
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              );
            }

            if (responseSnapshot.hasError ||
                responseSnapshot.data == null ||
                responseSnapshot.data!.statusCode != 200) {
              debugPrint(
                '🖼️ Media image failed ${responseSnapshot.data?.statusCode ?? responseSnapshot.error}: ${widget.url}',
              );
              return widget.fallback;
            }

            return Image.memory(
              responseSnapshot.data!.bodyBytes,
              height: widget.height,
              width: widget.width,
              fit: widget.fit,
              filterQuality: widget.filterQuality,
              gaplessPlayback: true,
              errorBuilder: (context, error, stackTrace) => widget.fallback,
            );
          },
        );
      },
    );
  }
}
