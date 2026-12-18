import 'dart:typed_data';

import 'hd_audio_cache_stub.dart'
    if (dart.library.io) 'hd_audio_cache_io.dart' as impl;

/// Caché local multiplataforma (archivo en disco en Android/iOS, memoria en Web)
/// para audios HD descargados de Firebase Storage (`/audio_hd/{questionId}.mp3`)
/// y audios MP3 generados bajo demanda vía `synthesizeChirpTts`.
class HdAudioLocalCache {
  static Future<Uint8List?> read(String namespace, String key) =>
      impl.readCachedAudio(namespace, key);

  static Future<String?> write(
    String namespace,
    String key,
    Uint8List bytes,
  ) =>
      impl.writeCachedAudio(namespace, key, bytes);

  static Future<String?> getLocalFilePath(String namespace, String key) =>
      impl.getCachedAudioPath(namespace, key);
}
