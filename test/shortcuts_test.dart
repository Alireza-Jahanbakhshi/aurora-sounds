import 'package:aurora_sounds/app/shortcuts.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

PlayerShortcut? _resolve(
  LogicalKeyboardKey key, {
  bool isRepeat = false,
  bool control = false,
  bool alt = false,
  bool meta = false,
  bool typing = false,
  bool routeIsCurrent = true,
}) {
  return resolvePlayerShortcut(
    key: key,
    isRepeat: isRepeat,
    control: control,
    alt: alt,
    meta: meta,
    typing: typing,
    routeIsCurrent: routeIsCurrent,
  );
}

void main() {
  test('letter shortcuts toggle player state', () {
    expect(_resolve(LogicalKeyboardKey.keyM), PlayerShortcut.toggleMute);
    expect(_resolve(LogicalKeyboardKey.keyS), PlayerShortcut.toggleShuffle);
    expect(_resolve(LogicalKeyboardKey.keyR), PlayerShortcut.cycleRepeat);
    expect(_resolve(LogicalKeyboardKey.keyL), PlayerShortcut.toggleLyrics);
    expect(_resolve(LogicalKeyboardKey.keyE), PlayerShortcut.editTrack);
  });

  test('navigation and volume shortcuts resolve', () {
    expect(_resolve(LogicalKeyboardKey.space), PlayerShortcut.togglePlay);
    expect(
      _resolve(LogicalKeyboardKey.arrowLeft),
      PlayerShortcut.seekBackward,
    );
    expect(
      _resolve(LogicalKeyboardKey.arrowRight),
      PlayerShortcut.seekForward,
    );
    expect(
      _resolve(LogicalKeyboardKey.arrowLeft, control: true),
      PlayerShortcut.previous,
    );
    expect(
      _resolve(LogicalKeyboardKey.arrowRight, control: true),
      PlayerShortcut.next,
    );
    expect(_resolve(LogicalKeyboardKey.arrowUp), PlayerShortcut.volumeUp);
    expect(_resolve(LogicalKeyboardKey.arrowDown), PlayerShortcut.volumeDown);
  });

  test('control shortcuts work while typing', () {
    expect(
      _resolve(LogicalKeyboardKey.keyO, control: true, typing: true),
      PlayerShortcut.addFiles,
    );
    expect(
      _resolve(LogicalKeyboardKey.keyF, control: true, typing: true),
      PlayerShortcut.focusSearch,
    );
  });

  test('shortcuts are ignored while typing or behind a dialog', () {
    expect(_resolve(LogicalKeyboardKey.keyM, typing: true), isNull);
    expect(_resolve(LogicalKeyboardKey.space, typing: true), isNull);
    expect(
      _resolve(LogicalKeyboardKey.keyM, routeIsCurrent: false),
      isNull,
    );
    expect(_resolve(LogicalKeyboardKey.keyM, isRepeat: true), isNull);
    expect(_resolve(LogicalKeyboardKey.keyM, alt: true), isNull);
    expect(_resolve(LogicalKeyboardKey.space), isNotNull);
  });
}
