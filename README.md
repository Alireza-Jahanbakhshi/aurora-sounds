# 🎵 Aurora Sounds - A Gift of Music

<div align="center">

<div align="center">

<img src="assets/images/banner.png" alt="Aurora Sounds" width="800">

**A Modern, Elegant Music Player for Windows**

</div>


[![Version](https://img.shields.io/badge/version-1.0.0-blue.svg)](https://github.com/Alireza-Jahanbakhshi/aurora-sounds/releases)
[![Flutter](https://img.shields.io/badge/Flutter-3.0+-blue.svg)](https://flutter.dev)
[![License](https://img.shields.io/badge/license-MIT-green.svg)](LICENSE)
[![Platform](https://img.shields.io/badge/platform-Windows-blue.svg)]()
[![PRs Welcome](https://img.shields.io/badge/PRs-welcome-brightgreen.svg)](CONTRIBUTING.md)
[![Maintenance](https://img.shields.io/badge/Maintained%3F-yes-green.svg)](https://github.com/Alireza-Jahanbakhshi/aurora-sounds/graphs/commit-activity)
[![GitHub release](https://img.shields.io/github/release/Alireza-Jahanbakhshi/aurora-sounds.svg)](https://github.com/Alireza-Jahanbakhshi/aurora-sounds/releases/)
[![GitHub downloads](https://img.shields.io/github/downloads/Alireza-Jahanbakhshi/aurora-sounds/total.svg)](https://github.com/Alireza-Jahanbakhshi/aurora-sounds/releases/)

</div>

---
<div align="center">

### 💝 Created with Love

**Aurora Sounds was created by Alireza Jahanbakhshi & Marzieh Afzali.**

<img src="https://github.com/Alireza-Jahanbakhshi.png" width="50" height="50" style="border-radius: 50%;">
&nbsp;❤️&nbsp;
<img src="https://github.com/Mrzie-Afzali.png" width="50" height="50" style="border-radius: 50%;">

</div>

---

## 💝 A Special Note

> **This project is a gift to everyone, created with love on the occasion of our wedding.**
>
> Music brings people together, and we wanted to share something beautiful with the world.
>
> Just as music fills our hearts with joy, we hope this player brings harmony to your daily life.
>
> With love ❤️
> **Alireza & Marzieh**

---

## 📋 Table of Contents

* [✨ Features](#-features)
* [📸 Screenshots](#-screenshots)
* [🚀 Quick Start](#-quick-start)
* [🎯 How to Use](#-how-to-use)
* [💻 Technical Details](#-technical-details)
* [🔧 Development](#-development)
* [🤝 Contributing](#-contributing)
* [💝 Support Aurora Sounds](#-support-aurora-sounds)
* [📜 License](#-license)
* [🙏 Acknowledgments](#-acknowledgments)
* [📊 Project Status](#-project-status)
* [🎯 Roadmap](#-roadmap)

---

## ✨ Features

### 🎵 Music Management

* **Drag & Drop** support for easy music import
* **Batch import** multiple audio files at once
* **Smart sorting** by Title, Artist, Album, Genre, Date Added, and File Size
* **Powerful search** across all metadata fields
* **Persistent playlist** — your library saves between sessions
* **Clear playlist** functionality with confirmation

### 🎨 Visual Experience

* **Liquid Glass** design with stunning transparency effects
* **Animated waveform** visualization during playback
* **Dynamic glowing** effects that react to music
* **Album art display** with automatic extraction
* **Customizable visual intensity** settings
* **Dark theme** optimized for long listening sessions

### 📝 Metadata & Lyrics

* **Edit metadata** — Title, Artist, Album, Genre, Year, Track #
* **Sync lyrics support** with LRC files
* **Auto-scrolling lyrics** with current line highlighting
* **Album art management** — add or change cover images
* **Comprehensive tag editing** including composer, language, and country
* **Support for embedded lyrics** in audio files

### 🎮 Playback Controls

* **Play / Pause / Next / Previous**
* **Shuffle mode** for random playback
* **Repeat modes** — repeat all or repeat one
* **Volume control** with mute toggle
* **Seek bar** for precise navigation
* **Auto-play** on startup option
* **Keyboard shortcuts** for quick control

### 🔧 Advanced Features

* **Automatic update checker** — stays current with GitHub releases
* **Settings persistence** — remembers your preferences
* **Window management** with resize and center
* **Multiple audio formats** support
* **Error handling** with user-friendly messages
* **File locking prevention** during metadata editing

---


## 📸 Screenshots

<div align="center">

### 🎵 Main Player

<img src="assets/images/app_main.png" alt="Aurora Sounds Main Player" width="800">

<br><br>

### 📚 Library

<img src="assets/images/library_view.png" alt="Aurora Sounds Library" width="800">

<br><br>

### 📝 Metadata Editor

<img src="assets/images/metadata_editor.png" alt="Aurora Sounds Metadata Editor" width="800">

<br><br>

### ⚙️ Settings

<img src="assets/images/settings.png" alt="Aurora Sounds Settings" width="800">

</div>

---

## 🚀 Quick Start

### Prerequisites

* **Windows 10 / 11** (64-bit)
* No additional dependencies required — everything is bundled!

### Installation

#### Option 1: Download the Latest Release — Recommended

1. Visit the [Releases Page](https://github.com/Alireza-Jahanbakhshi/aurora-sounds/releases)
2. Download the latest `aurora_sounds.exe`
3. Run the executable — no installation required
4. Enjoy your music! 🎵

#### Option 2: Build from Source

```bash
# Clone the repository
git clone https://github.com/Alireza-Jahanbakhshi/aurora-sounds.git

cd aurora-sounds

# Get dependencies
flutter pub get

# Run the application
flutter run -d windows

# Build release version
flutter build windows --release
```

The executable will be available at:

```text
build/windows/runner/Release/aurora_sounds.exe
```

---

## 🎯 How to Use

### Adding Music

1. Click the **+** button in the sidebar.
2. Select audio files from your computer.
3. Multiple files can be selected at once.
4. Or simply drag and drop files into the application.
5. Files are automatically scanned for metadata and album art.

### Playing Music

1. Click any song in the playlist to start playback.
2. Use the **Play / Pause** button or press **Spacebar**.
3. Navigate with **Next / Previous** buttons or **Arrow Keys**.
4. Seek by dragging the progress slider.
5. Use **Shuffle** for random playback order.

### Editing Metadata

1. Click the **✎ Edit** button next to a track.
2. Modify tags, lyrics, or cover art.
3. Click **Save Changes**.
4. Metadata is written directly to the audio file.

### Customizing the Experience

Click the **⚙️ Settings** button to:

* Toggle waveform visualization
* Adjust visual effects intensity
* Enable or disable auto-play on startup
* Control lyrics display
* Configure player preferences

All settings are saved automatically.

### Managing Your Library

* Search for any track using the search bar.
* Sort tracks using the sort dropdown.
* Remove individual tracks with the **✕** button.
* Clear the entire playlist using the trash icon.

---

## 💻 Technical Details

### Supported Audio Formats

| Format | Extension       | Playback |  Metadata  |
| ------ | --------------- | :------: | :--------: |
| MP3    | `.mp3`          |  ✅ Full  |   ✅ Full   |
| FLAC   | `.flac`         |  ✅ Full  |   ✅ Full   |
| M4A    | `.m4a`          |  ✅ Full  |   ✅ Full   |
| OGG    | `.ogg`, `.oga`  |  ✅ Full  |   ✅ Full   |
| Opus   | `.opus`         |  ✅ Full  |   ✅ Full   |
| WAV    | `.wav`          |  ✅ Full  | ⚠️ Limited |
| AIFF   | `.aif`, `.aiff` |  ✅ Full  | ⚠️ Limited |
| WMA    | `.wma`          |  ✅ Full  | ⚠️ Limited |

### Tech Stack

| Component         | Technology                                  |
| ----------------- | ------------------------------------------- |
| Framework         | Flutter 3.0+                                |
| Audio Engine      | `audioplayers ^6.1.0`                       |
| Metadata          | `flutter_taglib ^1.5.2`                     |
| UI                | Custom Liquid Glass Design                  |
| Storage           | `shared_preferences ^2.2.2`                 |
| File Handling     | `file_picker ^8.0.0`, `desktop_drop ^0.7.1` |
| Window Management | `window_manager ^0.5.2`                     |
| Update Checking   | `http ^1.2.0`                               |

### Architecture

* **State Management:** `setState`
* **Animation:** `AnimationController` with `TickerProvider`
* **Audio Processing:** `DeviceFileSource` for local playback
* **Lyrics Parsing:** Custom LRC parser with timestamp support
* **File Locking:** Retry mechanism with exponential backoff

---

## 🔧 Development

### Setup Development Environment

```bash
# Clone the repository
git clone https://github.com/Alireza-Jahanbakhshi/aurora-sounds.git

cd aurora-sounds

# Install Flutter dependencies
flutter pub get

# Run the application
flutter run -d windows

# Run with hot reload
flutter run -d windows --hot

# Build release version
flutter build windows --release
```

### Project Structure

```text
aurora_sounds/
├── lib/
│   └── main.dart              # Main application file
├── windows/                   # Windows-specific code
├── pubspec.yaml               # Dependencies and metadata
├── README.md                  # This file
└── LICENSE                    # MIT License
```

### Code Style

* Follow the Flutter style guide.
* Use `flutter format` for automatic formatting.
* Use `flutter analyze` for static analysis.
* Comment complex logic and public APIs.

### Building for Release

```bash
# Clean previous builds
flutter clean

# Build Windows release
flutter build windows --release
```

The output will be:

```text
build/windows/runner/Release/
```

---

## 🤝 Contributing

We welcome contributions! Here's how you can help.

### Ways to Contribute

* 🐛 Report bugs and issues
* 💡 Suggest new features
* 📝 Improve documentation
* 🔧 Submit pull requests
* 🌐 Translate the application

### Development Workflow

1. Fork the repository.
2. Create a feature branch:

```bash
git checkout -b feature/amazing-feature
```

3. Commit your changes:

```bash
git commit -m "Add some amazing feature"
```

4. Push the branch:

```bash
git push origin feature/amazing-feature
```

5. Open a Pull Request.

### Pull Request Guidelines

* Update the `README.md` with details of changes when appropriate.
* Update the `CHANGELOG.md` with relevant changes.
* Ensure all tests pass.
* Follow the existing code style.
* Keep commits clean and meaningful.

### Bug Reports

When filing a bug report, please include:

* Your Windows version
* Steps to reproduce the issue
* Expected behavior vs. actual behavior
* Screenshots if applicable
* Log files or error messages

---

# 💝 Support Aurora Sounds

<div align="center">

## 🎵 Enjoying Aurora Sounds?

Aurora Sounds is a passion project created with love.

### **Donations are completely optional.**

You can use, enjoy, and share Aurora Sounds without donating anything.

If you would like to support future development, maintenance, and improvements,
you can make a voluntary contribution using one of the cryptocurrency addresses below.

**Thank you for supporting independent software development. ❤️**

</div>

---

## 💳 Cryptocurrency Donations

> ### 💝 Optional Support
>
> There is absolutely **no obligation to donate**.
>
> Aurora Sounds is free to use. Donations simply help support future development, bug fixes, improvements, and new features.

---

### 🟣 TRON (TRX)

**Network:** TRON / TRC-20

**Wallet Address:**

```text

```

> 💡 **Tip:** Select the address above and copy it before opening your wallet application.

---

### 🔷 Ethereum (ETH)

**Network:** Ethereum / ERC-20

**Wallet Address:**

```text

```

> 💡 **Tip:** Select the address above and copy it before opening your wallet application.

---

### 🟠 Bitcoin (BTC)

**Network:** Bitcoin

**Wallet Address:**

```text

```

> 💡 **Tip:** Select the address above and copy it before opening your wallet application.

---

## 🔐 Important — Before Sending

Please verify the **cryptocurrency**, **network**, and **complete wallet address** carefully before making a transaction.

* ⚠️ Cryptocurrency transactions are generally irreversible.
* ⚠️ Only send the correct cryptocurrency to its corresponding address.
* ⚠️ Make sure you are using the correct network.
* ⚠️ Always verify the complete wallet address before confirming a transaction.
* ⚠️ Never send funds to an address claiming to represent Aurora Sounds unless it is listed in this README.
* 💝 Donations are completely voluntary.
* 🎵 You do **not** need to donate to download, install, or use Aurora Sounds.

> **Aurora Sounds will never require a donation as a condition for using the application.**

---

## 🌟 Other Ways to Support

You don't need to send money to support the project.

You can also help by:

* ⭐ Starring the repository
* 📢 Sharing Aurora Sounds with friends
* 🐛 Reporting bugs
* 💡 Suggesting features
* 📝 Improving documentation
* 🌐 Helping with translations
* 🔧 Contributing code
* ❤️ Simply continuing to use Aurora Sounds

---

<div align="center">

## ❤️ Every Contribution Helps

Whether you donate, report a bug, suggest a feature,
share the project, or simply enjoy the music —

### **Thank you for being part of Aurora Sounds. 🎵**

<br>

<a href="https://github.com/Alireza-Jahanbakhshi/aurora-sounds">

<img src="https://img.shields.io/badge/⭐%20Star%20Aurora%20Sounds-7B71FF?style=for-the-badge&logo=github&logoColor=white" alt="Star Aurora Sounds">

</a>

 

<a href="https://github.com/Alireza-Jahanbakhshi/aurora-sounds/issues">

<img src="https://img.shields.io/badge/🐛%20Report%20a%20Bug-FF5C7A?style=for-the-badge&logo=github&logoColor=white" alt="Report a Bug">

</a>

 

<a href="https://github.com/Alireza-Jahanbakhshi/aurora-sounds/discussions">

<img src="https://img.shields.io/badge/💬%20Join%20Discussions-5B8DEF?style=for-the-badge&logo=github&logoColor=white" alt="GitHub Discussions">

</a>

</div>

---

## 📜 License

This project is licensed under the MIT License.

```text
MIT License

Copyright (c) ထ Alireza & Marzieh 

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
```

---

## 🙏 Acknowledgments

Special thanks to:

* **Flutter Team** for the amazing framework that makes cross-platform development possible.
* **All contributors** who helped shape this project.
* **Our families and friends** for their unwavering support.
* **The open-source community** for providing incredible tools and libraries.
* **Music lovers everywhere** who inspire us to create better experiences.

### Libraries Used

* [audioplayers](https://pub.dev/packages/audioplayers) — Audio playback
* [file_picker](https://pub.dev/packages/file_picker) — File selection
* [flutter_taglib](https://pub.dev/packages/flutter_taglib) — Metadata editing
* [window_manager](https://pub.dev/packages/window_manager) — Window management
* [shared_preferences](https://pub.dev/packages/shared_preferences) — Settings persistence
* [desktop_drop](https://pub.dev/packages/desktop_drop) — Drag and drop
* [url_launcher](https://pub.dev/packages/url_launcher) — URL handling
* [awesome_snackbar_content](https://pub.dev/packages/awesome_snackbar_content) — Notifications

---

### 🎵 Project

- **Repository:** [Aurora Sounds](https://github.com/Alireza-Jahanbakhshi/aurora-sounds)
- **Issues:** [Report a Bug](https://github.com/Alireza-Jahanbakhshi/aurora-sounds/issues)
- **Discussions:** [GitHub Discussions](https://github.com/Alireza-Jahanbakhshi/aurora-sounds/discussions)
- **Releases:** [Download Aurora Sounds](https://github.com/Alireza-Jahanbakhshi/aurora-sounds/releases)

---

## 📊 Project Status

* ✅ **Active Development** — Regular updates and improvements
* ✅ **Stable Release** — Ready for daily use
* ✅ **Community Supported** — Open to contributions
* 🔄 **Roadmap** — See the roadmap below for future plans

### Recent Updates

* ✅ Fixed playlist sorting on startup
* ✅ Added mini snackbar notifications
* ✅ Implemented automatic update checker
* ✅ Improved metadata editing performance
* ✅ Enhanced error handling for file operations

---

## 🎯 Roadmap

### Planned Features

* [ ] Playlist export/import — M3U, PLS
* [ ] Equalizer with presets
* [ ] Last.fm scrobbling
* [ ] YouTube Music integration
* [ ] Podcast support
* [ ] Android version
* [ ] Linux version
* [ ] IOS version
* [ ] Dark/Light theme toggle
* [ ] Sleep timer
* [ ] Crossfade between tracks
* [ ] Gapless playback
* [ ] Audio visualizer

---

<div align="center">

## 🎶 Made with ❤️ for the love of music

> *"Where words fail, music speaks."*
> — Hans Christian Andersen

**[⬆ Back to Top](#-aurora-sounds---a-gift-of-music)**

</div>
