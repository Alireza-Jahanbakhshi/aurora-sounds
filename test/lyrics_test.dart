import 'package:aurora_sounds/models/lyrics.dart';
import 'package:aurora_sounds/services/update_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Lyrics.parse', () {
    test('parses timed lines and sorts them', () {
      final lyrics = Lyrics.parse(
        '[00:12.50]Second line\n'
        '[00:05.00]First line\n',
      );

      expect(lyrics.isSynced, isTrue);
      expect(lyrics.lines, hasLength(2));
      expect(lyrics.lines.first.text, 'First line');
      expect(
        lyrics.lines.first.timestamp,
        const Duration(seconds: 5),
      );
      expect(
        lyrics.lines.last.timestamp,
        const Duration(seconds: 12, milliseconds: 500),
      );
    });

    test('supports multiple timestamps on one line', () {
      final lyrics = Lyrics.parse('[00:01.00][00:10.00]Chorus');
      expect(lyrics.lines, hasLength(2));
      expect(lyrics.lines[0].text, 'Chorus');
      expect(lyrics.lines[1].timestamp, const Duration(seconds: 10));
    });

    test('reads metadata and applies offset', () {
      final lyrics = Lyrics.parse(
        '[ti:Song]\n[ar:Artist]\n[offset:500]\n[00:02.00]Hello',
      );
      expect(lyrics.title, 'Song');
      expect(lyrics.artist, 'Artist');
      expect(
        lyrics.lines.single.timestamp,
        const Duration(seconds: 2, milliseconds: 500),
      );
    });

    test('falls back to plain text when there are no timestamps', () {
      final lyrics = Lyrics.parse('Line one\nLine two');
      expect(lyrics.isSynced, isFalse);
      expect(lyrics.plainText, 'Line one\nLine two');
    });

    test('finds the active line by position', () {
      final lyrics = Lyrics.parse(
        '[00:01.00]One\n[00:03.00]Two\n[00:06.00]Three',
      );
      expect(lyrics.indexAt(const Duration(milliseconds: 500)), -1);
      expect(lyrics.indexAt(const Duration(seconds: 1)), 0);
      expect(lyrics.indexAt(const Duration(seconds: 4)), 1);
      expect(lyrics.indexAt(const Duration(seconds: 9)), 2);
    });
  });

  group('UpdateChecker.isNewerVersion', () {
    test('compares semantic versions', () {
      expect(UpdateChecker.isNewerVersion('1.1.0', '1.0.9'), isTrue);
      expect(UpdateChecker.isNewerVersion('v1.2', '1.2.0'), isFalse);
      expect(UpdateChecker.isNewerVersion('1.0.0', '1.0.1'), isFalse);
      expect(UpdateChecker.isNewerVersion('', '1.0.0'), isFalse);
    });
  });
}
