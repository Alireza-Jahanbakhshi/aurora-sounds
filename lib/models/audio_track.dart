import 'dart:typed_data';

class AudioTrack {
  AudioTrack({
    required this.path,
    required this.name,
    required this.size,
    required this.dateAdded,
  });

  final String path;
  final String name;
  final int size;
  final DateTime dateAdded;

  String title = '';
  String artist = '';
  String album = 'Unknown Album';
  String albumArtist = '';
  String genre = '';
  String composer = '';
  String language = '';
  String country = '';
  String quality = '';
  String lyrics = '';
  String comment = '';

  int year = 0;
  int track = 0;

  String format = '';
  String coverMime = '';
  Duration duration = Duration.zero;
  int bitrate = 0;
  int sampleRate = 0;
  int channels = 0;

  Uint8List? albumArt;

  /// Full tag data (extended properties) has been loaded for this track.
  bool detailsLoaded = false;

  bool get hasLyrics => lyrics.trim().isNotEmpty;
}
