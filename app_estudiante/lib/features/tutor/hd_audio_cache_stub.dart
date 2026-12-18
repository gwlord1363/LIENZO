import 'dart:typed_data';

final Map<String, Uint8List> _memCache = <String, Uint8List>{};
const int _maxMemEntries = 40;

String _k(String namespace, String key) => '$namespace::$key';

Future<Uint8List?> readCachedAudio(String namespace, String key) async {
  return _memCache[_k(namespace, key)];
}

Future<String?> writeCachedAudio(
  String namespace,
  String key,
  Uint8List bytes,
) async {
  final composite = _k(namespace, key);
  _memCache[composite] = bytes;
  while (_memCache.length > _maxMemEntries) {
    _memCache.remove(_memCache.keys.first);
  }
  return null;
}

Future<String?> getCachedAudioPath(String namespace, String key) async {
  return null;
}
