import 'dart:io';
import 'dart:typed_data';
import 'package:path_provider/path_provider.dart';

String _sanitize(String raw) =>
    raw.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');

Future<File> _resolveFile(String namespace, String key) async {
  final baseDir = await getTemporaryDirectory();
  final dir = Directory('${baseDir.path}/esfm_${_sanitize(namespace)}');
  if (!await dir.exists()) {
    await dir.create(recursive: true);
  }
  return File('${dir.path}/${_sanitize(key)}.mp3');
}

Future<Uint8List?> readCachedAudio(String namespace, String key) async {
  try {
    final file = await _resolveFile(namespace, key);
    if (await file.exists()) {
      final bytes = await file.readAsBytes();
      if (bytes.isNotEmpty) return bytes;
    }
  } catch (_) {}
  return null;
}

Future<String?> writeCachedAudio(
  String namespace,
  String key,
  Uint8List bytes,
) async {
  try {
    final file = await _resolveFile(namespace, key);
    await file.writeAsBytes(bytes, flush: true);
    return file.path;
  } catch (_) {
    return null;
  }
}

Future<String?> getCachedAudioPath(String namespace, String key) async {
  try {
    final file = await _resolveFile(namespace, key);
    if (await file.exists()) {
      return file.path;
    }
  } catch (_) {}
  return null;
}
