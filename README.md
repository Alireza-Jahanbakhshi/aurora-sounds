# Aurora Sounds

[![Version](https://img.shields.io/badge/version-1.1.4-7b71ff)](pubspec.yaml)
[![Flutter](https://img.shields.io/badge/Flutter-3.38+-02569B?logo=flutter&logoColor=white)](https://flutter.dev)
[![Platform](https://img.shields.io/badge/platform-Windows%2010%2F11-0078D6?logo=windows&logoColor=white)]()
[![License](https://img.shields.io/badge/license-MIT-blue)](LICENSE)

A local music player for Windows with a dark liquid-glass interface. Build your own library from local audio files, edit tags and cover art, follow synced lyrics, and control playback from the keyboard - no account or connection required.

This release makes opening music from Explorer reuse the running Aurora Sounds window and fixes the built-in update check.

![Aurora Sounds](assets/images/banner.png)

## Highlights in 1.1.4

- **Single running window** - opening a song from Explorer while Aurora Sounds is already open sends the track to that window, brings it to the front, adds the song to the library, and plays it there.
- **Working update check** - the app now reads the public GitHub release feed, shows the new version when one is available, and reports a clear error if GitHub cannot be reached.
- **Direct update download** - clicking the update action opens the latest installer download.
- **Play from Explorer** - launching Aurora Sounds with a file adds that file to the library and plays it right away. The installer registers a right-click **Play with Aurora Sounds** action and an Open With entry for MP3, FLAC, M4A, OGG, Opus, WAV, AIFF, and WMA.
- **Tag saving fixed** - updates now merge with existing tags instead of clearing the tag map, writes are verified, read-only files are unlocked automatically, and locked files are retried.
- **Lyrics follow playback** - the active line is highlighted and the lyrics panel scrolls smoothly to keep it in view.
- **Faster player** - position updates use a fixed timer, progress and lyrics rebuild independently, the waveform uses a lightweight custom painter, and library scanning runs in parallel worker isolates.
- **Shortcuts work globally** - playback, seeking, volume, shuffle, repeat, lyrics, metadata editing, search, and file import respond even after clicking controls; shortcuts pause while typing.
- **Windows startup fixed** - bundles the matching VC++ runtime with the app, so the window opens on systems that only have an older `MSVCP140.dll`.
- **Metadata editor** - grouped fields, cover preview, file details, validation, `.lrc` import, and clear in-dialog error messages.
- **Lyrics options** - auto-scroll, timestamps, text size, alignment, `.lrc` sidecar files, and click-to-seek.
- **Redesigned player UI** - clean sidebar, now-playing header, responsive controls, and subtle aurora lighting.

## Features

### Library

- Add files with the file picker, drag and drop, or by dropping a folder. Folders are scanned recursively.
- Right-click an audio file in Explorer and choose **Play with Aurora Sounds** to add it and play it immediately.
- Restores tracks on launch with tags, artwork, and duration.
- Search across title, artist, album, genre, and lyrics.
- Sort by title, artist, album, genre, date added, or file size, ascending or descending.
- Remove single tracks or clear the library. Audio files on disk are never deleted.

### Playback

- Play, pause, next, and previous with a queued playlist.
- Shuffle and repeat modes: off, all, and one.
- Previous restarts the current track after three seconds of playback.
- Seek by dragging the progress bar or clicking a timestamp in the lyrics panel.
- Volume and mute are persisted.
- Animated waveform and artwork glow can be disabled or toned down.

### Metadata and artwork

- Read and write title, artist, album, album artist, genre, composer, year, track number, comment, language, country, quality, lyrics, and cover art.
- Replace or remove cover art. PNG and JPEG are detected automatically.
- Shows format, bitrate, sample rate, channels, and duration.
- Validates title, year, and track number.
- Import lyrics from `.lrc` and `.txt` files.

### Lyrics

- Reads timed lyrics from the embedded `LYRICS` tag.
- Falls back to a `.lrc` file with the same base name in the audio file's folder.
- Plain embedded lyrics are shown when no timestamps are available.
- Supports multiple timestamps per line, `[mm:ss]`, `[mm:ss.xx]`, `[mm:ss.xxx]`, `[offset:]`, metadata tags, and enhanced-LRC word tags.
- Click a synced line to seek to that time.
- Active line is highlighted and kept in view by smooth auto-scroll.

### Settings

| Setting | Default | Description |
| --- | --- | --- |
| Auto-play on startup | `true` | Start the first track when the library loads |
| Waveform | `true` | Show the animated waveform while playing |
| Visual effects | `true` | Artwork glow and shadow effects |
| Effect intensity | `100%` | Glow and waveform strength (`20%` to `200%`) |
| Show lyrics panel | `true` | Display lyrics below the artwork |
| Lyrics auto-scroll | `true` | Keep the active lyric line in view |
| Lyrics timestamps | `true` | Show the time next to each synced line |
| Lyrics alignment | `Center` | Left or center aligned lyric lines |
| Lyrics text size | `15` | Base font size for lyrics (`13` to `19`) |

Settings are stored per user with `shared_preferences`.

### Updates

Aurora Sounds checks the latest public GitHub release three seconds after launch and on demand from the sidebar. When a newer version is available, the sidebar shows an update action that downloads the latest installer. If the check cannot reach GitHub, the app tells you instead of pretending you are up to date.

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

Playback is handled by `audioplayers`. Formats with limited tag containers may reject some fields and show a warning instead of failing the whole save.

## Installation

Download the latest release from [Releases](https://github.com/Alireza-Jahanbakhshi/aurora-sounds/releases) and run the Windows setup.

Requirements:

- Windows 10 or 11 (64-bit)

### Build from source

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
|-- assets/images/                    # README images
|-- windows/                          # Windows runner and CMake files
|-- pubspec.yaml
```

## Development

```bash
flutter pub get
flutter analyze
flutter test
flutter run -d windows
```

- Version numbers are defined in `pubspec.yaml`, `lib/app/app_info.dart`, and `windows/runner/Runner.rc`.
- Release builds bundle the VC++ runtime from `windows/runner/runtime/` next to the executable.
- The tag writer releases the playback source before opening a file with TagLib and restores playback afterwards.
- Lyrics settings use the `aurora_lyrics_*` preference keys.

## Credits

- Contributions by [Marzieh Afzali](https://github.com/Mrzie-Afzali).
- Metadata powered by TagLib through [flutter_taglib](https://pub.dev/packages/flutter_taglib).
- Playback by [audioplayers](https://pub.dev/packages/audioplayers).

## Support

Donations are optional and do not unlock any features.

| Network | Address |
| --- | --- |
| TRX (TRON) | [`TYJEV6ttaMqphxZH36CpMCoGn887RMB43r`](https://tronscan.org/#/address/TYJEV6ttaMqphxZH36CpMCoGn887RMB43r) |
| USDT (TRC-20) | [`TYJEV6ttaMqphxZH36CpMCoGn887RMB43r`](https://tronscan.org/#/address/TYJEV6ttaMqphxZH36CpMCoGn887RMB43r) |
| BTC | [`bc1qny7h6t65mpk8qxrhgpen5p08czjhjxcqujcjkg`](https://blockchair.com/bitcoin/address/bc1qny7h6t65mpk8qxrhgpen5p08czjhjxcqujcjkg) |

Copy an address:

TRX / USDT (TRC-20)

```text
TYJEV6ttaMqphxZH36CpMCoGn887RMB43r
```

BTC

```text
bc1qny7h6t65mpk8qxrhgpen5p08czjhjxcqujcjkg
```

Always verify the coin, network, and full address before sending.

## Contributing

Bug reports, feature ideas, and pull requests are welcome through [Issues](https://github.com/Alireza-Jahanbakhshi/aurora-sounds/issues).

## License

[MIT](LICENSE)
