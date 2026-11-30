import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';

import '../../../utils/app_preferences.dart';
import '../model/downloaded_file.dart';

/// Files the app downloaded (bills, challans, contracts, offer / stock exports ...).
///
/// The files live on the phone, so several accounts on one phone would see each other's downloads.
/// Every saved file is recorded under the user who downloaded it (a per-user folder for the app copy and
/// an owner index for the phone's Downloads folder), and the Downloads screen lists only the current
/// user's files. Files saved before this (no recorded owner) are not listed.
class DownloadsService {
  DownloadsService._();

  /// Test hooks.
  static Future<String?> Function() currentUserId = AppPreferences.getUserId;
  static Future<Directory> Function() documentsDirectory = getApplicationDocumentsDirectory;

  static Future<String> _userKey() async {
    final id = (await currentUserId() ?? '').trim();
    return id.isEmpty ? 'guest' : id;
  }

  static Future<Directory> _userFolder() async {
    final base = await documentsDirectory();
    final folder = Directory('${base.path}${Platform.pathSeparator}downloads${Platform.pathSeparator}${await _userKey()}');
    if (!await folder.exists()) await folder.create(recursive: true);
    return folder;
  }

  static Future<File> _indexFile() async {
    final base = await documentsDirectory();
    return File('${base.path}${Platform.pathSeparator}downloads_owners.json');
  }

  /// {user id: [file targets]} of files saved to the phone's Downloads folder.
  static Future<Map<String, List<String>>> _readIndex() async {
    try {
      final file = await _indexFile();
      if (!await file.exists()) return {};
      final raw = jsonDecode(await file.readAsString());
      if (raw is! Map) return {};
      return {
        for (final entry in raw.entries)
          '${entry.key}': [for (final item in (entry.value is List ? entry.value as List : const [])) '$item'],
      };
    } catch (_) {
      return {};
    }
  }

  static Future<void> _writeIndex(Map<String, List<String>> index) async {
    final file = await _indexFile();
    await file.writeAsString(jsonEncode(index), flush: true);
  }

  static Future<void> _remember(String target) async {
    final index = await _readIndex();
    final key = await _userKey();
    final list = index.putIfAbsent(key, () => <String>[]);
    if (!list.contains(target)) list.add(target);
    await _writeIndex(index);
  }

  static Future<void> _forget(String target) async {
    final index = await _readIndex();
    var changed = false;
    for (final list in index.values) {
      changed = list.remove(target) || changed;
    }
    if (changed) await _writeIndex(index);
  }

  static const MethodChannel _channel = MethodChannel(
    'com.zappkode.daalsetu/downloads',
  );

  static Future<List<DownloadedFile>> listFiles() async {
    final files = <DownloadedFile>[];
    final mine = (await _readIndex())[await _userKey()]?.toSet() ?? const <String>{};
    if (Platform.isAndroid && mine.isNotEmpty) {
      try {
        final raw = await _channel.invokeMethod<List<dynamic>>('listDownloads');
        files.addAll(
          (raw ?? const <dynamic>[])
              .whereType<Map<dynamic, dynamic>>()
              .map(DownloadedFile.fromMap)
              // Only files this user downloaded.
              .where((file) => file.target.isNotEmpty && mine.contains(file.target)),
        );
      } on MissingPluginException catch (error) {
        // An APK built before the Downloads feature: show what the app saved itself.
        debugPrint('📂 Native downloads list unavailable ($error); showing app files.');
      }
    }
    // Files saved inside the app (iOS, and the Android fallback in saveBytes); a file also in the phone's
    // Downloads folder is listed once.
    final listedNames = files.map((file) => file.name).toSet();
    files.addAll((await _appFiles()).where((file) => !listedNames.contains(file.name)));
    files.sort((a, b) => b.modifiedAt.compareTo(a.modifiedAt));
    return files;
  }

  static Future<List<DownloadedFile>> _appFiles() async {
    final directory = await _userFolder();
    final entries = await directory
        .list()
        .where((entry) => entry is File)
        .toList();
    final files = <DownloadedFile>[];
    for (final entry in entries.whereType<File>().where((f) => _isDocument(f.path))) {
      final stat = await entry.stat();
      files.add(
        DownloadedFile(
          name: entry.uri.pathSegments.last,
          target: entry.path,
          size: stat.size,
          modifiedAt: stat.modified,
          mimeType: mimeTypeFor(entry.path),
        ),
      );
    }
    return files;
  }

  /// The documents folder also holds plugin/cache files; list only real downloads.
  static bool _isDocument(String path) =>
      mimeTypeFor(path) != 'application/octet-stream';

  static Future<String> saveBytes({
    required String fileName,
    required List<int> bytes,
    String? mimeType,
  }) async {
    final safeName = fileName.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
    final type = mimeType ?? mimeTypeFor(safeName);

    // Always save to the user's folder in the app's documents first so it is GUARANTEED
    // to be available in that user's Downloads screen and never lost.
    final directory = await _userFolder();
    final file = File('${directory.path}${Platform.pathSeparator}$safeName');
    await file.writeAsBytes(bytes, flush: true);

    if (Platform.isAndroid) {
      final args = <String, dynamic>{
        'fileName': safeName,
        'bytes': Uint8List.fromList(bytes),
        'mimeType': type,
      };
      try {
        // Phone's Downloads folder (and so the app's Downloads screen).
        final uri = await _channel.invokeMethod<String>('saveFileToDownloads', args);
        if (uri != null && uri.isNotEmpty) {
          await _remember(uri);
          return uri;
        }
      } catch (error) {
        // Older APK or duplicate file / scoped storage collision: try fallback or preserve app copy
        if (type == 'application/pdf') {
          try {
            final uri = await _channel.invokeMethod<String>('savePdfToDownloads', args);
            if (uri != null && uri.isNotEmpty) {
              await _remember(uri);
              return uri;
            }
          } catch (_) {}
        }
        debugPrint('📂 Native downloads save exception ($error); app document copy preserved: ${file.path}');
      }
    }

    return file.path;
  }

  static Future<bool> open(DownloadedFile file) async {
    if (Platform.isAndroid) {
      final opened = await _channel.invokeMethod<bool>(
        'openDownload',
        <String, dynamic>{'target': file.target, 'mimeType': file.mimeType},
      );
      if (opened == true) return true;
    }
    final result = await OpenFilex.open(file.target, type: file.mimeType);
    return result.type == ResultType.done;
  }

  static Future<bool> delete(DownloadedFile file) async {
    if (Platform.isAndroid && file.target.startsWith('content://')) {
      final deleted = await _channel.invokeMethod<bool>(
            'deleteDownload',
            <String, dynamic>{'target': file.target},
          ) ??
          false;
      if (deleted) await _forget(file.target);
      return deleted;
    }
    final localFile = File(file.target);
    if (!await localFile.exists()) return false;
    await localFile.delete();
    return true;
  }

  static String mimeTypeFor(String fileName) {
    final extension = fileName.split('.').last.toLowerCase();
    return switch (extension) {
      'pdf' => 'application/pdf',
      'xlsx' =>
        'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
      'xls' => 'application/vnd.ms-excel',
      'csv' => 'text/csv',
      'jpg' || 'jpeg' => 'image/jpeg',
      'png' => 'image/png',
      'mp4' => 'video/mp4',
      _ => 'application/octet-stream',
    };
  }
}
