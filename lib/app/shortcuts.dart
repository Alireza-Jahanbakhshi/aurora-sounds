import 'package:flutter/services.dart';

enum PlayerShortcut {
  togglePlay,
  seekBackward,
  seekForward,
  previous,
  next,
  volumeUp,
  volumeDown,
  toggleMute,
  toggleShuffle,
  cycleRepeat,
  toggleLyrics,
  editTrack,
  addFiles,
  focusSearch,
}

PlayerShortcut? resolvePlayerShortcut({
  required LogicalKeyboardKey key,
  required bool isRepeat,
  required bool control,
  required bool alt,
  required bool meta,
  required bool typing,
  required bool routeIsCurrent,
}) {
  if (!routeIsCurrent || alt || meta) return null;

  if (control && key == LogicalKeyboardKey.keyO) {
    return PlayerShortcut.addFiles;
  }
  if (control && key == LogicalKeyboardKey.keyF) {
    return PlayerShortcut.focusSearch;
  }
  if (typing) return null;

  if (key == LogicalKeyboardKey.space) {
    if (control || isRepeat) return null;
    return PlayerShortcut.togglePlay;
  }
  if (key == LogicalKeyboardKey.arrowLeft) {
    return control ? PlayerShortcut.previous : PlayerShortcut.seekBackward;
  }
  if (key == LogicalKeyboardKey.arrowRight) {
    return control ? PlayerShortcut.next : PlayerShortcut.seekForward;
  }
  if (key == LogicalKeyboardKey.arrowUp) return PlayerShortcut.volumeUp;
  if (key == LogicalKeyboardKey.arrowDown) return PlayerShortcut.volumeDown;

  if (control || isRepeat) return null;

  if (key == LogicalKeyboardKey.keyM) return PlayerShortcut.toggleMute;
  if (key == LogicalKeyboardKey.keyS) return PlayerShortcut.toggleShuffle;
  if (key == LogicalKeyboardKey.keyR) return PlayerShortcut.cycleRepeat;
  if (key == LogicalKeyboardKey.keyL) return PlayerShortcut.toggleLyrics;
  if (key == LogicalKeyboardKey.keyE) return PlayerShortcut.editTrack;
  return null;
}
