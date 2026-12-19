import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_taglib/flutter_taglib.dart';

import '../models/audio_track.dart';

class MetadataWriteException implements Exception {
  MetadataWriteException(this.message);

  final String message;

  @override
  String toString() => message;
}

class TagWriteRequest {
  const TagWriteRequest({
    required this.title,
    required this.artist,
    required this.album,
    required this.albumArtist,
    required this.genre,
    required this.composer,
    required this.year,
    required this.track,
    required this.comment,
    required this.lyrics,
    required this.language,
    required this.country,
    required this.quality,
    required this.cover,
    required this.coverMime,
    required this.coverChanged,
  });

  final String title;
  final String artist;
  final String album;
  final String albumArtist;
  final String genre;
  final String composer;
  final int year;
  final int track;
  final String comment;
  final String lyrics;
  final String language;
  final String country;
  final String quality;
  final Uint8List? cover;
  final String coverMime;
  final bool coverChanged;
}

class MetadataService {
  static const Set<String> audioExtensions = {
    'mp3',
    'flac',
    'm4a',
    'mp4',
    'ogg',
    'oga',
    'opus',
    'wav',
    'aif',
    'aiff',
    'wma',
  };

  static bool isAudioFile(String path) {
    final lower = path.toLowerCase();
    final dot = lower.lastIndexOf('.');
    if (dot < 0) return false;
    return audioExtensions.contains(lower.substring(dot + 1));
  }

  /// TagLib and File expect native separators. Older versions of the app stored
  /// playlist entries with forward slashes, which could break saving on Windows.
  static String nativePath(String path) {
    if (Platform.isWindows) return path.replaceAll('/', r'\');
    return path;
  }

  static String baseName(String fileName) {
    return fileName.replaceFirst(RegExp(r'\.[^.]+$'), '');
  }

  static String fallbackTitle(String fileName) {
    final base = baseName(fileName);
    final parts = base.split(' - ');
    return parts.length > 1 ? parts.sublist(1).join(' - ').trim() : base.trim();
  }

  static String fallbackArtist(String fileName) {
    final base = baseName(fileName);
    final parts = base.split(' - ');
    return parts.length > 1 ? parts.first.trim() : 'Unknown Artist';
  }

  /// Fast parallel scan used when loading or importing a batch of tracks.
  /// Extended fields (album artist, composer, lyrics language metadata) are
  /// filled later by [read] when the track is played or edited.
  static Future<void> readBatch(List<AudioTrack> tracks) async {
    if (tracks.isEmpty) return;
    for (final track in tracks) {
      _applyFallbacks(track);
    }
    if (!TagLibFile.isSupported) return;

    try {
      final results = await TagLibFile.readBatchAsync(
        tracks.map((track) => nativePath(track.path)).toList(growable: false),
        readCover: true,
        audioPropertiesStyle: TagLibAudioPropertiesStyle.fast,
      );

      final byPath = <String, BatchTagMetadata>{
        for (final item in results) nativePath(item.path): item,
      };

      for (final track in tracks) {
        final item = byPath[nativePath(track.path)];
        if (item == null || !item.success) continue;

        track.title = _clean(item.title, fallbackTitle(track.name));
        track.artist = _clean(item.artist, fallbackArtist(track.name));
        track.album = _clean(item.album, 'Unknown Album');
        track.genre = item.genre.trim();
        track.comment = item.comment.trim();
        track.year = item.year;
        track.track = item.track;
        track.lyrics = item.lyrics.trim();
        track.format = item.format.trim();
        track.duration = item.duration;
        track.bitrate = item.bitrate;
        track.sampleRate = item.sampleRate;
        track.channels = item.channels;

        final cover = item.coverData;
        if (cover != null && cover.isNotEmpty) {
          track.albumArt = cover;
          track.coverMime = 'image/jpeg';
        }
      }
    } catch (_) {
      // Keep filename-based fallbacks when batch scanning is unavailable.
    }
  }

  static Future<void> read(
    AudioTrack track, {
    bool includeCover = true,
  }) async {
    _applyFallbacks(track);

    if (!TagLibFile.isSupported) {
      track.detailsLoaded = true;
      return;
    }

    TagLibFile? file;
    try {
      file = TagLibFile.open(nativePath(track.path));
      if (file == null) return;

      final props = file.properties;
      track.title = _clean(file.title, fallbackTitle(track.name));
      track.artist = _clean(file.artist, fallbackArtist(track.name));
      track.album = _clean(file.album, 'Unknown Album');
      track.genre = file.genre.trim();
      track.year = file.year;
      track.track = file.track;
      track.comment = file.comment.trim();
      track.albumArtist = _property(
        props,
        const [TagProperties.albumArtist, 'ALBUM ARTIST', 'ALBUMARTIST'],
      );
      track.composer = _property(props, const [TagProperties.composer]);
      track.lyrics = _property(
        props,
        const [
          TagProperties.lyrics,
          'LYRICS',
          'UNSYNCEDLYRICS',
          'SYNCEDLYRICS',
        ],
      );
      track.language = _property(props, const ['LANGUAGE']);
      track.country = _property(props, const ['COUNTRY']);
      track.quality = _property(props, const ['QUALITY']);

      track.format = file.format ?? '';
      track.duration = file.duration;
      track.bitrate = file.bitrate;
      track.sampleRate = file.sampleRate;
      track.channels = file.channels;

      if (includeCover) {
        if (file.hasCover) {
          track.albumArt = file.coverData;
          track.coverMime = file.coverMimeType ?? 'image/jpeg';
        } else {
          track.albumArt = null;
          track.coverMime = '';
        }
      }
    } catch (_) {
      // Keep filename-based fallbacks when a file cannot be parsed.
    } finally {
      file?.close();
      track.detailsLoaded = true;
    }
  }

  static Future<List<String>> write(String rawPath, TagWriteRequest data) async {
    if (!TagLibFile.isSupported) {
      throw MetadataWriteException(
        'The TagLib native library is not available on this platform.',
      );
    }

    final path = nativePath(rawPath);
    if (!await File(path).exists()) {
      throw MetadataWriteException('The audio file no longer exists on disk.');
    }

    String? lastFailure;

    // Retry a few times: the player may still be releasing the file, or the
    // file may have the Windows read-only attribute set (common for ripped
    // tracks). On retries that attribute is cleared before reopening.
    for (var attempt = 0; attempt < 4; attempt++) {
      if (attempt > 0) {
        await _clearReadOnly(path);
        await Future<void>.delayed(Duration(milliseconds: 180 * attempt));
      }

      TagLibFile? file;
      try {
        file = TagLibFile.open(path);
        if (file == null) {
          lastFailure = TagLibFile.lastError ??
              'The file could not be opened for editing.';
          continue;
        }

        file.title = data.title.trim();
        file.artist = data.artist.trim();
        file.album = data.album.trim();
        file.genre = data.genre.trim();
        file.year = data.year;
        file.track = data.track;
        file.comment = data.comment.trim();

        // TagLib's setProperties replaces the complete property map instead of
        // merging. Start from the current map and update every edited field so
        // standard tags and unedited custom properties are preserved.
        final props = <String, List<String>>{
          for (final entry in file.properties.entries)
            entry.key: List<String>.from(entry.value),
        };

        void put(String key, String value) {
          final text = value.trim();
          if (text.isEmpty) {
            props.remove(key);
          } else {
            props[key] = [text];
          }
        }

        put(TagProperties.title, data.title);
        put(TagProperties.artist, data.artist);
        put(TagProperties.album, data.album);
        put(TagProperties.albumArtist, data.albumArtist);
        put(TagProperties.genre, data.genre);
        put(TagProperties.composer, data.composer);
        put(TagProperties.comment, data.comment);
        put(TagProperties.lyrics, data.lyrics);
        put('LANGUAGE', data.language);
        put('COUNTRY', data.country);
        put('QUALITY', data.quality);
        if (data.year > 0) {
          put(TagProperties.date, '${data.year}');
          props.remove(TagProperties.year);
        } else {
          props.remove(TagProperties.date);
          props.remove(TagProperties.year);
        }
        if (data.track > 0) {
          put(TagProperties.trackNumber, '${data.track}');
        } else {
          props.remove(TagProperties.trackNumber);
        }

        file.setProperties(props);

        final warnings = <String>[];
        if (data.coverChanged) {
          final coverUpdated = file.setCover(
            data: data.cover,
            mimeType: data.coverMime.trim().isEmpty
                ? 'image/jpeg'
                : data.coverMime.trim(),
          );
          if (!coverUpdated) {
            warnings.add('Cover art could not be updated for this file format.');
          }
        }

        TagLibFile.lastError = null;
        final saved = file.save();
        if (saved) return warnings;

        lastFailure = TagLibFile.lastError ??
            'The file could not be written. It may be read-only or in use by another program.';
      } catch (error) {
        lastFailure = error.toString();
      } finally {
        file?.close();
      }
    }

    throw MetadataWriteException(
      'Could not save tags for "${baseName(path.split(Platform.pathSeparator).last)}". '
      '${lastFailure ?? 'The file may be read-only or in use by another program.'} '
      'If the track is in a protected folder, move it to a writable folder or run Aurora Sounds as administrator.',
    );
  }

  /// Reads the file back to make sure the tags really landed on disk.
  static Future<bool> verify(String rawPath, TagWriteRequest data) async {
    if (!TagLibFile.isSupported) return false;
    TagLibFile? file;
    try {
      file = TagLibFile.open(nativePath(rawPath));
      if (file == null) return false;
      return file.title.trim() == data.title.trim() &&
          file.artist.trim() == data.artist.trim() &&
          file.album.trim() == data.album.trim();
    } catch (_) {
      return false;
    } finally {
      file?.close();
    }
  }

  static Future<void> _clearReadOnly(String path) async {
    if (!Platform.isWindows) return;
    try {
      await Process.run('attrib', ['-R', path]);
    } catch (_) {}
  }

  static void _applyFallbacks(AudioTrack track) {
    track.title = fallbackTitle(track.name);
    track.artist = fallbackArtist(track.name);
    track.album = 'Unknown Album';
    track.genre = '';
    track.albumArtist = '';
    track.composer = '';
    track.language = '';
    track.country = '';
    track.quality = '';
    track.lyrics = '';
    track.comment = '';
    track.year = 0;
    track.track = 0;
    track.format = '';
    track.bitrate = 0;
    track.sampleRate = 0;
    track.channels = 0;
  }

  static String _property(Map<String, List<String>> props, List<String> keys) {
    for (final key in keys) {
      final values = props[key];
      if (values != null &&
          values.isNotEmpty &&
          values.first.trim().isNotEmpty) {
        return values.first.trim();
      }
    }
    return '';
  }

  static String _clean(String? value, String fallback) {
    final text = value?.trim() ?? '';
    return text.isEmpty ? fallback : text;
  }
}
