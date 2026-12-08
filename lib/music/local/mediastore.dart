// Android's media index. Reading it is what makes local scanning work under
// scoped storage: the system already knows every audio file, its tags and its
// duration, without the app listing a single folder.

import 'dart:io';

import 'package:flutter/services.dart';

const _channel = MethodChannel('yesplaymusic/library');

/// One row of `MediaStore.Audio.Media`. Primitive fields only, so it can cross isolates.
class MediaStoreTrack {
  const MediaStoreTrack({
    required this.path,
    required this.title,
    required this.artist,
    required this.album,
    required this.albumArtist,
    required this.year,
    required this.disc,
    required this.number,
    required this.durationMs,
    required this.size,
    required this.modifiedMs,
  });

  final String path, title, artist, album, albumArtist;
  final int year, disc, number, durationMs, size, modifiedMs;

  static MediaStoreTrack? fromMap(Object? raw) {
    if (raw is! Map) return null;
    final path = (raw['path'] as String?) ?? '';
    if (path.isEmpty) return null;
    String text(String key) => (raw[key] as String?) ?? '';
    int number(String key) => (raw[key] as num?)?.toInt() ?? 0;
    return MediaStoreTrack(
      path: path,
      title: text('title'),
      artist: text('artist'),
      album: text('album'),
      albumArtist: text('albumArtist'),
      year: number('year'),
      disc: number('disc'),
      number: number('number'),
      durationMs: number('duration'),
      size: number('size'),
      modifiedMs: number('modified'),
    );
  }
}

/// Audio rows the media index has for [folders], or null when it can't be used
/// (not Android, missing permission, platform error) so the caller walks the
/// folders with dart:io instead.
Future<List<MediaStoreTrack>?> queryMediaStoreTracks(
  List<String> folders,
) async {
  if (!Platform.isAndroid) return null;
  try {
    final rows = await _channel.invokeMethod<List<Object?>>('queryAudio', {
      'folders': folders,
    });
    if (rows == null) return null;
    return [for (final row in rows) ?MediaStoreTrack.fromMap(row)];
  } on PlatformException {
    return null;
  } on MissingPluginException {
    return null;
  }
}
