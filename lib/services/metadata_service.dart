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

  static Future<void> read(
    AudioTrack track, {
    bool includeCover = true,
  }) async {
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

    if (!TagLibFile.isSupported) return;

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

    TagLibFile? file;
    try {
      file = TagLibFile.open(path);
    } catch (error) {
      throw MetadataWriteException(error.toString());
    }
    if (file == null) {
      throw MetadataWriteException(
        TagLibFile.lastError ??
            'The file could not be opened. It may be corrupted or locked by another program.',
      );
    }

    try {
      file.title = data.title.trim();
      file.artist = data.artist.trim();
      file.album = data.album.trim();
      file.genre = data.genre.trim();
      file.year = data.year;
      file.track = data.track;
      file.comment = data.comment.trim();

      file.setProperties({
        TagProperties.albumArtist: _values(data.albumArtist),
        TagProperties.composer: _values(data.composer),
        TagProperties.lyrics: _values(data.lyrics),
        'LANGUAGE': _values(data.language),
        'COUNTRY': _values(data.country),
        'QUALITY': _values(data.quality),
      });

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
      if (!saved) {
        throw MetadataWriteException(
          TagLibFile.lastError ??
              'The file could not be written. It may be read-only or still in use by another program.',
        );
      }

      return warnings;
    } finally {
      file.close();
    }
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

  static List<String> _values(String value) {
    final text = value.trim();
    return text.isEmpty ? const [] : [text];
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
