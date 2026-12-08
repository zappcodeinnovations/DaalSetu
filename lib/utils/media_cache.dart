import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:video_player/video_player.dart';

/// Offer photos and videos are fetched once. Their links carry the file's own id and a replaced file gets a
/// new id, so a saved copy never goes stale. Other private files (KYC, company papers) are never kept here.
class MediaCache {
  static bool keeps(Uri uri) =>
      uri.path.contains('/api/product-media/') || uri.path.contains('/media/product');

  static const int _memoryLimit = 40 * 1024 * 1024;
  static const int _diskLimit = 300 * 1024 * 1024;

  static final Map<String, Uint8List> _memory = {};
  static final Map<String, Future<Uint8List?>> _loading = {};
  static final Set<String> _saving = {};
  static int _memoryBytes = 0;

  /// Tests run without a disk copy, so one test never gets another's file.
  static bool get _useDisk => !kIsWeb && !Platform.environment.containsKey('FLUTTER_TEST');

  static String _name(Uri uri) => uri.path.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');

  static Future<Directory?> _folder() async {
    if (!_useDisk) return null;
    try {
      final folder = Directory('${(await getTemporaryDirectory()).path}/offer_media');
      if (!folder.existsSync()) folder.createSync(recursive: true);
      return folder;
    } catch (_) {
      return null; // no storage: this run still keeps photos in memory
    }
  }

  static Future<File?> _saved(Uri uri) async {
    if (!keeps(uri)) return null;
    final folder = await _folder();
    if (folder == null) return null;
    final file = File('${folder.path}/${_name(uri)}');
    return file.existsSync() && file.lengthSync() > 0 ? file : null;
  }

  /// A photo already in memory: shown at once, with no spinner.
  static Uint8List? peek(Uri uri) => _memory[_name(uri)];

  static void _remember(String name, Uint8List bytes) {
    _memoryBytes -= _memory.remove(name)?.length ?? 0;
    _memory[name] = bytes;
    _memoryBytes += bytes.length;
    while (_memoryBytes > _memoryLimit && _memory.length > 1) {
      _memoryBytes -= _memory.remove(_memory.keys.first)!.length;
    }
  }

  /// The photo's bytes: from memory, else the saved copy, else the server (once, however many ask).
  /// Null when the server refuses; a failure is not remembered.
  static Future<Uint8List?> image(Uri uri, Map<String, String> headers) {
    final name = _name(uri);
    final held = _memory[name];
    if (held != null) return SynchronousFuture(held);
    return _loading[name] ??= _loadImage(uri, headers, name).whenComplete(() {
      _loading.remove(name);
    });
  }

  static Future<Uint8List?> _loadImage(Uri uri, Map<String, String> headers, String name) async {
    final file = await _saved(uri);
    if (file != null) {
      final bytes = file.readAsBytesSync();
      _remember(name, bytes);
      return bytes;
    }
    final response = await http.get(uri, headers: headers);
    if (response.statusCode != 200) return null;
    _remember(name, response.bodyBytes);
    final folder = await _folder();
    if (folder != null) {
      try {
        File('${folder.path}/$name').writeAsBytesSync(response.bodyBytes);
        _trim(folder);
      } catch (_) {}
    }
    return response.bodyBytes;
  }

  /// A player for the video: the saved copy when there is one, else it streams while a copy is saved.
  static Future<VideoPlayerController> videoController(
    Uri uri,
    String? token, {
    VideoPlayerOptions? options,
  }) async {
    final file = await _saved(uri);
    if (file != null) return VideoPlayerController.file(file, videoPlayerOptions: options);
    final hasToken = token != null && token.isNotEmpty;
    // Native players can drop custom headers, so the preview endpoint also accepts the token as ?token=.
    final remote = hasToken ? uri.replace(queryParameters: {...uri.queryParameters, 'token': token}) : uri;
    final headers = hasToken ? {'Authorization': 'Bearer $token'} : const <String, String>{};
    if (keeps(uri)) _saveVideo(uri, remote, headers);
    return VideoPlayerController.networkUrl(remote, httpHeaders: headers, videoPlayerOptions: options);
  }

  static Future<void> _saveVideo(Uri uri, Uri remote, Map<String, String> headers) async {
    final folder = await _folder();
    final name = _name(uri);
    if (folder == null || !_saving.add(name)) return;
    final part = File('${folder.path}/$name.part');
    final client = http.Client();
    try {
      final response = await client.send(http.Request('GET', remote)..headers.addAll(headers));
      if (response.statusCode == 200) {
        await response.stream.pipe(part.openWrite());
        part.renameSync('${folder.path}/$name');
        _trim(folder);
      }
    } catch (_) {
      // Cut off: the next visit streams again.
      if (part.existsSync()) part.deleteSync();
    } finally {
      client.close();
      _saving.remove(name);
    }
  }

  /// The oldest copies go first once the folder is over its limit.
  static void _trim(Directory folder) {
    final files = folder.listSync().whereType<File>().toList()
      ..sort((a, b) => a.lastModifiedSync().compareTo(b.lastModifiedSync()));
    var total = files.fold<int>(0, (sum, file) => sum + file.lengthSync());
    for (final file in files) {
      if (total <= _diskLimit) break;
      total -= file.lengthSync();
      file.deleteSync();
    }
  }

  /// On logout: the next account starts with nothing saved.
  static Future<void> clear() async {
    _memory.clear();
    _memoryBytes = 0;
    try {
      (await _folder())?.deleteSync(recursive: true);
    } catch (_) {}
  }
}
