class LyricLine {
  const LyricLine({required this.timestamp, required this.text});

  final Duration timestamp;
  final String text;
}

class Lyrics {
  const Lyrics({
    required this.lines,
    required this.plainText,
    this.title = '',
    this.artist = '',
    this.album = '',
    this.source = '',
  });

  static const Lyrics empty = Lyrics(lines: [], plainText: '');

  final List<LyricLine> lines;
  final String plainText;
  final String title;
  final String artist;
  final String album;

  /// Where the lyrics came from: `Embedded`, `LRC file` or `Unsynced`.
  final String source;

  bool get isSynced => lines.isNotEmpty;
  bool get isEmpty => lines.isEmpty && plainText.trim().isEmpty;

  static final RegExp _metaPattern = RegExp(
    r'^\[(ti|ar|al|by|offset|length|re|ve):(.*)\]$',
    caseSensitive: false,
  );
  static final RegExp _timePattern = RegExp(
    r'\[(\d{1,3}):(\d{1,2})(?:[.:](\d{1,3}))?\]',
  );
  static final RegExp _wordPattern = RegExp(
    r'<\d{1,3}:\d{1,2}(?:[.:]\d{1,3})?>',
  );

  factory Lyrics.parse(String content, {String source = ''}) {
    final text = content.replaceFirst('\uFEFF', '');
    final rawLines = text.split(RegExp(r'\r\n|\r|\n'));

    final meta = <String, String>{};
    final entries = <LyricLine>[];
    final plain = <String>[];

    for (final raw in rawLines) {
      final line = raw.trim();
      if (line.isEmpty) continue;

      final metaMatch = _metaPattern.firstMatch(line);
      if (metaMatch != null) {
        meta[metaMatch.group(1)!.toLowerCase()] = metaMatch.group(2)!.trim();
        continue;
      }

      final matches = _timePattern.allMatches(line).toList();
      if (matches.isEmpty) {
        plain.add(line);
        continue;
      }

      final lyric = line
          .replaceAll(_timePattern, '')
          .replaceAll(_wordPattern, '')
          .trim();
      if (lyric.isEmpty) continue;

      for (final match in matches) {
        final minutes = int.parse(match.group(1)!);
        final seconds = int.parse(match.group(2)!);
        final fraction = match.group(3);
        var millis = 0;
        if (fraction != null) {
          if (fraction.length == 1) {
            millis = int.parse(fraction) * 100;
          } else if (fraction.length == 2) {
            millis = int.parse(fraction) * 10;
          } else {
            millis = int.parse(fraction);
          }
        }
        entries.add(
          LyricLine(
            timestamp: Duration(
              minutes: minutes,
              seconds: seconds,
              milliseconds: millis,
            ),
            text: lyric,
          ),
        );
      }
    }

    final offsetMs = int.tryParse(meta['offset'] ?? '') ?? 0;
    if (offsetMs != 0) {
      for (var i = 0; i < entries.length; i++) {
        final shifted =
            entries[i].timestamp + Duration(milliseconds: offsetMs);
        entries[i] = LyricLine(
          timestamp: shifted.isNegative ? Duration.zero : shifted,
          text: entries[i].text,
        );
      }
    }

    entries.sort((a, b) => a.timestamp.compareTo(b.timestamp));
    final isSynced = entries.isNotEmpty;

    return Lyrics(
      lines: entries,
      plainText: isSynced ? '' : plain.join('\n').trim(),
      title: meta['ti'] ?? '',
      artist: meta['ar'] ?? '',
      album: meta['al'] ?? '',
      source: source,
    );
  }

  /// Returns the index of the active line, or -1 before the first timestamp.
  int indexAt(Duration position) {
    if (lines.isEmpty) return -1;
    if (position < lines.first.timestamp) return -1;

    var low = 0;
    var high = lines.length - 1;
    var result = -1;
    while (low <= high) {
      final mid = (low + high) >> 1;
      if (lines[mid].timestamp <= position) {
        result = mid;
        low = mid + 1;
      } else {
        high = mid - 1;
      }
    }
    return result;
  }
}
