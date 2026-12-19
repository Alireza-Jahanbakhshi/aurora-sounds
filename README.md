# Aurora Sounds

[![Version](https://img.shields.io/badge/version-1.1.1-7b71ff)](pubspec.yaml)
[![Flutter](https://img.shields.io/badge/Flutter-3.38+-02569B?logo=flutter&logoColor=white)](https://flutter.dev)
[![Platform](https://img.shields.io/badge/platform-Windows%2010%2F11-0078D6?logo=windows&logoColor=white)]()
[![License](https://img.shields.io/badge/license-MIT-blue)](LICENSE)

A local music player for Windows with a dark liquid-glass interface, reliable tag editing, synced lyrics, and a drag-and-drop library. Aurora Sounds keeps your music on your machine: add your own audio files, edit their metadata and artwork, and play them without an account or an internet connection.

This release is the stable Windows build. It fixes the startup crash seen on systems with an older MSVC runtime, improves tag writing while a track is loaded, rebuilds the player UI, adds a full lyrics panel with saved options, and packages everything with a branded Inno Setup installer.

![Aurora Sounds](assets/images/app_main.png)

## Highlights in 1.1.1

- **Windows startup fixed** - the release bundles the VC++ runtime that matches the plugin toolchain (`windows/runner/runtime/`), so the app opens correctly even when `System32` contains an older `MSVCP140.dll`. The installer ships the same runtime files.
- **Branded installer** - `installer.iss` uses the app icon, a custom wizard side image, and a custom header image (`installer/wizard.bmp`, `installer/small.bmp`).
- **Tag editing fixed** - the player releases the audio source before TagLib opens a file for writing, then restores playback position. Saving metadata while a track is loaded no longer fails with a locked-file error.
- **Reliable file handling** - library paths use native Windows separators, tag writes are verified by reading the file back, and errors are shown inside the metadata editor.
- **Redesigned player UI** - cleaner sidebar, clearer now-playing header, responsive controls, draggable progress seeking, proper empty states, and subtle aurora background lighting.
- **Professional lyrics panel** - handles multi-timestamp LRC lines, `.lrc` sidecar files next to the audio file, click-to-seek, smooth auto-scroll, and inline options.
- **Lyrics options** - auto-scroll, timestamps, text size, and alignment can be changed from the lyrics panel menu or Settings and are remembered between sessions.
- **Improved metadata editor** - grouped tag sections, cover preview, file details, validation, `.lrc` import, and in-dialog error reporting.
- **Keyboard shortcuts** - control playback, seeking, volume, lyrics, metadata editing, search, and file import from the keyboard.

## Features

### Library

- Add files with the file picker, drag and drop, or by dropping a folder. Folders are scanned recursively for supported audio files.
- Tracks are restored on launch with their tags, artwork, and duration.
- Search across title, artist, album, genre, and lyrics.
- Sort by title, artist, album, genre, date added, or file size in ascending or descending order.
- Remove single tracks or clear the library. Audio files on disk are never deleted.
- Duplicate paths are ignored regardless of separator style.

### Playback

- Play, pause, stop, next, and previous with a queued playlist.
- Shuffle and three repeat modes: off, all, and one.
- In shuffle mode, next and previous always pick a different track.
- Pressing previous restarts the current track when more than three seconds have elapsed.
- Seek by dragging the progress bar or clicking a timestamp in the lyrics panel.
- Volume and mute are persisted. Playback stops cleanly at the end of the library when repeat is off.
- The waveform and artwork glow react to playback and can be disabled or toned down.

### Metadata and artwork

- Read and write title, artist, album, album artist, genre, composer, year, track number, comment, language, country, quality, lyrics, and cover art.
- Cover art can be replaced or removed. PNG and JPEG are detected automatically.
- The editor shows format, bitrate, sample rate, channels, and duration for the file.
- Field validation covers title, year, and track number.
- Lyrics can be pasted directly or imported from an `.lrc` or `.txt` file.
- Metadata is written with TagLib through `flutter_taglib`.

### Lyrics

- Timed lyrics are read from the embedded `LYRICS` tag when present.
- If the embedded lyrics are not timed, Aurora looks for a `.lrc` file with the same base name in the audio file's folder.
- Plain embedded lyrics are used as a fallback for tracks without timestamps.
- LRC parsing supports multiple timestamps per line, `[mm:ss]`, `[mm:ss.xx]`, `[mm:ss.xxx]`, the `[offset:]` tag, metadata tags (`ti`, `ar`, `al`), and strips enhanced-LRC word tags.
- Clicking a synced line seeks to that timestamp.
- The active line is highlighted and the panel scrolls smoothly to keep it centered.

### Settings

| Setting | Default | Description |
| --- | --- | --- |
| Auto-play on startup | `true` | Start the first track when the library finishes loading |
| Waveform | `true` | Show the animated waveform while playing |
| Visual effects | `true` | Artwork glow and shadow effects |
| Effect intensity | `100%` | Strength of the glow and waveform effects (`20%` to `200%`) |
| Show lyrics panel | `true` | Display lyrics below the artwork |
| Lyrics auto-scroll | `true` | Keep the active lyric line in view |
| Lyrics timestamps | `true` | Show the time next to each synced line |
| Lyrics alignment | `Center` | Left or center aligned lyric lines |
| Lyrics text size | `15` | Base font size for lyrics (`13` to `19`) |

All settings are stored per user with `shared_preferences`.

### Updates

Aurora Sounds checks the latest GitHub release three seconds after launch and on demand from the sidebar or Settings. When a newer version is available, the sidebar shows a download action that opens the release page. Update checks fail silently when offline.

## Screenshots

| Main player | Library |
| --- | --- |
| ![Main player](assets/images/app_main.png) | ![Library](assets/images/library_view.png) |

| Metadata editor | Settings |
| --- | --- |
| ![Metadata editor](assets/images/metadata_editor.png) | ![Settings](assets/images/settings.png) |

## Keyboard shortcuts

| Shortcut | Action |
| --- | --- |
| `Space` | Play or pause |
| `Left` / `Right` | Seek backward or forward 5 seconds |
| `Ctrl` + `Left` / `Right` | Previous or next track |
| `Up` / `Down` | Volume up or down |
| `M` | Mute or unmute |
| `S` | Toggle shuffle |
| `R` | Cycle repeat mode |
| `L` | Show or hide lyrics |
| `E` | Edit metadata of the current track |
| `Ctrl` + `O` | Add music files |
| `Ctrl` + `F` | Focus the library search |

Shortcuts are ignored while a text field has focus.

## Supported formats

| Format | Playback | Tags | Cover art |
| --- | :---: | :---: | :---: |
| MP3 | Yes | Yes | Yes |
| FLAC | Yes | Yes | Yes |
| M4A / MP4 | Yes | Yes | Yes |
| OGG / OGA | Yes | Yes | Yes |
| Opus | Yes | Yes | Yes |
| WAV | Yes | Yes | Depends on tag support |
| AIFF | Yes | Yes | Depends on tag support |
| WMA | Yes | Yes | Depends on tag support |

Playback is handled by `audioplayers`. Formats that TagLib recognises can usually be read and tagged; formats with limited tag containers may reject some fields and show a warning instead of failing the whole save.

## Installation

### Installer

Download `AuroraSounds-Setup-1.1.1.exe` from [Releases](https://github.com/Alireza-Jahanbakhshi/aurora-sounds/releases) and run it. The installer is built with Inno Setup from `installer.iss`, includes the app icon and wizard artwork, installs for the current user by default, and can optionally create a desktop shortcut.

### Build from source

Requirements:

- Windows 10 or 11 (64-bit)
- Flutter 3.38 or newer with the Windows desktop toolchain
- Visual Studio 2022 with the **Desktop development with C++** workload
- Inno Setup 6 (only needed to build the installer)

```bash
git clone https://github.com/Alireza-Jahanbakhshi/aurora-sounds.git
cd aurora-sounds
flutter pub get
flutter run -d windows
```

Build a release:

```bash
flutter build windows --release
```

Build the installer:

```bash
"C:\Program Files (x86)\Inno Setup 6\ISCC.exe" installer.iss
```

The installer is written to `dist\AuroraSounds-Setup-1.1.1.exe`.

## Project structure

```text
aurora-sounds/
|-- lib/
|   |-- main.dart                     # Entry point and window setup
|   |-- app/
|   |   |-- app_info.dart             # App name, version, repository links
|   |   |-- theme.dart                # Colors, Material theme, text styles
|   |-- models/
|   |   |-- app_settings.dart         # Persisted settings and defaults
|   |   |-- audio_track.dart          # Track metadata model
|   |   |-- lyrics.dart               # LRC parser and lyric model
|   |-- screens/
|   |   |-- home_page.dart            # Player, library sidebar, playback logic
|   |-- services/
|   |   |-- lyrics_service.dart       # Embedded and sidecar .lrc loading
|   |   |-- metadata_service.dart     # TagLib read/write/verify
|   |   |-- update_service.dart       # GitHub release update check
|   |-- widgets/
|       |-- glass.dart                # Glass panel and icon button
|       |-- lyrics_panel.dart         # Synced lyrics view and inline options
|       |-- metadata_dialog.dart      # Metadata and cover editor
|       |-- settings_dialog.dart      # Playback, appearance, lyrics settings
|       |-- toast.dart                # In-app notifications
|       |-- waveform.dart             # Animated waveform
|-- test/
|   |-- lyrics_test.dart              # LRC parser and version comparison tests
|   |-- ui_layout_test.dart           # Dialog layout tests
|-- installer/
|   |-- wizard.bmp                    # Inno Setup wizard side image
|   |-- small.bmp                     # Inno Setup header image
|-- windows/
|   |-- runner/runtime/               # Bundled Microsoft VC++ runtime DLLs
|   |-- ...                           # Windows runner resources and CMake files
|-- assets/images/                    # README screenshots
|-- installer.iss                     # Inno Setup installer script
|-- pubspec.yaml
```

## Development notes

- Run `flutter analyze` and `flutter test` before a release.
- Version numbers live in `pubspec.yaml`, `lib/app/app_info.dart`, `windows/runner/Runner.rc`, and `installer.iss`.
- Release builds copy the VC++ runtime from `windows/runner/runtime/` next to the executable. The runtime matches the MSVC toolset used for the plugin DLLs, so the app still starts on systems that only have an older `MSVCP140.dll` installed.
- The tag writer releases the playback source before opening a file with TagLib and restores playback afterwards. Keep this flow if you change how tracks are played.
- Lyrics settings are stored under the `aurora_lyrics_*` preference keys.

## Credits

- Created and maintained by [Alireza Jahanbakhshi](https://github.com/Alireza-Jahanbakhshi).
- Contributions by [Marzieh Afzali](https://github.com/Mrzie-Afzali).
- Audio metadata powered by TagLib through [flutter_taglib](https://pub.dev/packages/flutter_taglib).
- Playback by [audioplayers](https://pub.dev/packages/audioplayers).

## Support

Aurora Sounds is free and open source. Donations are optional.

| Network | Address |
| --- | --- |
| TRX (TRON) | `TYJEV6ttaMqphxZH36CpMCoGn887RMB43r` |
| USDT (TRC-20) | `TYJEV6ttaMqphxZH36CpMCoGn887RMB43r` |
| BTC | `bc1qny7h6t65mpk8qxrhgpen5p08czjhjxcqujcjkg` |

Always verify the coin, network, and full address before sending. Cryptocurrency transfers are generally irreversible.

## Contributing

Bug reports, feature ideas, and pull requests are welcome through [Issues](https://github.com/Alireza-Jahanbakhshi/aurora-sounds/issues).

## License

[MIT](LICENSE)
