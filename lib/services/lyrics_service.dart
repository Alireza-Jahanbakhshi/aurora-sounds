import 'dart:convert';
import 'dart:io';

import '../models/audio_track.dart';
import '../models/lyrics.dart';
import 'metadata_service.dart';

class LyricsService {
  /// Loads lyrics for a track. Priority:
  /// 1. Timed lyrics embedded in the audio file.
  /// 2. A `.lrc` file next to the audio file with the same base name.
  /// 3. Plain embedded lyrics.
  static Future<Lyrics> load(AudioTrack track) async {
    final embeddedText = track.lyrics.trim();
    Lyrics? plainEmbedded;

    if (embeddedText.isNotEmpty) {
      final parsed = Lyrics.parse(embeddedText, source: 'Embedded');
      if (parsed.isSynced) return parsed;
      if (!parsed.isEmpty) {
        plainEmbedded = Lyrics(
          lines: const [],
          plainText: parsed.plainText,
          title: parsed.title,
          artist: parsed.artist,
          album: parsed.album,
          source: 'Unsynced',
        );
      }
    }

    final fromFile = await _loadSiblingLrc(track);
    if (fromFile != null && !fromFile.isEmpty) return fromFile;

    return plainEmbedded ?? Lyrics.empty;
  }

  static Future<Lyrics?> _loadSiblingLrc(AudioTrack track) async {
    try {
      final directory = File(track.path).parent;
      if (!await directory.exists()) return null;

      final base = MetadataService.baseName(track.name).toLowerCase();
      await for (final entity in directory.list(followLinks: false)) {
        if (entity is! File) continue;
        final path = entity.path;
        if (!path.toLowerCase().endsWith('.lrc')) continue;

        final fileName = path.split(Platform.pathSeparator).last;
        final candidate = fileName.substring(0, fileName.length - 4).toLowerCase();
        if (candidate != base) continue;

        final content = await readTextFile(entity);
        final parsed = Lyrics.parse(content, source: 'LRC file');
        if (!parsed.isEmpty) return parsed;
      }
    } catch (_) {}
    return null;
  }

  static Future<String> readTextFile(File file) async {
    final bytes = await file.readAsBytes();
    try {
      return utf8.decode(bytes);
    } catch (_) {
      return latin1.decode(bytes);
    }
  }
}
