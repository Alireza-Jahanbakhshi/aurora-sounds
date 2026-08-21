import 'dart:io';
import 'dart:math';
import 'dart:async';
import 'dart:ui' as ui;
import 'dart:convert';

import 'package:audioplayers/audioplayers.dart';
import 'package:awesome_snackbar_content/awesome_snackbar_content.dart';
import 'package:desktop_drop/desktop_drop.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_taglib/flutter_taglib.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:window_manager/window_manager.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:http/http.dart' as http;

// ----------------------------- Update Checker -----------------------------

class UpdateChecker {
  static const String repoOwner = 'Alireza-Jahanbakhshi';
  static const String repoName = 'aurora-sounds';
  static const String currentVersion = '1.0.0';

  static Future<Map<String, dynamic>?> checkForUpdate() async {
    try {
      final url = Uri.parse(
          'https://api.github.com/repos/$repoOwner/$repoName/releases/latest');
      final response = await http.get(url);

      if (response.statusCode != 200) return null;

      final data = json.decode(response.body);
      final latestVersion =
          data['tag_name']?.toString().replaceFirst('v', '') ?? '';

      if (_isNewerVersion(latestVersion, currentVersion)) {
        return {
          'version': latestVersion,
          'url': data['html_url'] ?? '',
          'body': data['body'] ?? '',
          'name': data['name'] ?? '',
          'published_at': data['published_at'] ?? '',
        };
      }

      return null;
    } catch (e) {
      return null;
    }
  }

  static bool _isNewerVersion(String latest, String current) {
    try {
      final latestParts = latest.split('.').map(int.parse).toList();
      final currentParts = current.split('.').map(int.parse).toList();

      for (int i = 0; i < latestParts.length; i++) {
        if (i >= currentParts.length) return true;
        if (latestParts[i] > currentParts[i]) return true;
        if (latestParts[i] < currentParts[i]) return false;
      }
      return false;
    } catch (_) {
      return false;
    }
  }
}

// ----------------------------- Text Styles Extension -----------------------------

extension CustomTextStyles on BuildContext {
  TextStyle get displayLarge => const TextStyle(
        fontSize: 34,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.5,
        height: 1.2,
        color: Colors.white,
      );

  TextStyle get displayMedium => const TextStyle(
        fontSize: 26,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.3,
        height: 1.3,
        color: Colors.white,
      );

  TextStyle get displaySmall => const TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.2,
        height: 1.4,
        color: Colors.white,
      );

  TextStyle get headlineLarge => const TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.2,
        height: 1.5,
        color: Colors.white,
      );

  TextStyle get headlineMedium => const TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.15,
        height: 1.5,
        color: Colors.white,
      );

  TextStyle get bodyLarge => const TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w500,
        letterSpacing: 0.2,
        height: 1.6,
        color: Colors.white,
      );

  TextStyle get bodyMedium => const TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w400,
        letterSpacing: 0.1,
        height: 1.6,
        color: Colors.white70,
      );

  TextStyle get bodySmall => const TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w400,
        letterSpacing: 0.3,
        height: 1.5,
        color: Colors.white54,
      );

  TextStyle get labelLarge => const TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.5,
        height: 1.4,
        color: Colors.white,
      );

  TextStyle get labelMedium => const TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w500,
        letterSpacing: 0.4,
        height: 1.4,
        color: Colors.white70,
      );

  TextStyle get labelSmall => const TextStyle(
        fontSize: 10,
        fontWeight: FontWeight.w500,
        letterSpacing: 0.5,
        height: 1.3,
        color: Colors.white54,
      );
}

// ----------------------------- Liquid Glass Helpers -----------------------------

class LiquidGlassContainer extends StatelessWidget {
  final Widget child;
  final double blur;
  final double borderRadius;
  final Color? borderColor;
  final EdgeInsets padding;
  final Color? backgroundColor;
  final List<BoxShadow>? boxShadow;
  final double? width;
  final double? height;
  final double borderWidth;

  const LiquidGlassContainer({
    super.key,
    required this.child,
    this.blur = 40,
    this.borderRadius = 24,
    this.borderColor,
    this.padding = const EdgeInsets.all(16),
    this.backgroundColor,
    this.boxShadow,
    this.width,
    this.height,
    this.borderWidth = 2,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: blur, sigmaY: blur),
        child: Container(
          width: width,
          height: height,
          padding: padding,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(borderRadius),
            color: backgroundColor ?? Colors.white.withValues(alpha: 0.08),
            border: Border.all(
              color: borderColor ?? Colors.white.withValues(alpha: 0.2),
              width: borderWidth,
            ),
            boxShadow: boxShadow ??
                [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.2),
                    blurRadius: 20,
                    spreadRadius: 0,
                  ),
                ],
          ),
          child: child,
        ),
      ),
    );
  }
}

class LiquidGlassIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onPressed;
  final double size;
  final double iconSize;
  final Color? color;
  final Color? backgroundColor;
  final String? tooltip;
  final bool isLoading;

  const LiquidGlassIconButton({
    super.key,
    required this.icon,
    this.onPressed,
    this.size = 44,
    this.iconSize = 22,
    this.color,
    this.backgroundColor,
    this.tooltip,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip ?? '',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(size / 2),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(size / 2),
            child: BackdropFilter(
              filter: ui.ImageFilter.blur(sigmaX: 20, sigmaY: 20),
              child: Container(
                width: size,
                height: size,
                decoration: BoxDecoration(
                  color: backgroundColor ??
                      (onPressed != null
                          ? Colors.white.withValues(alpha: 0.08)
                          : Colors.white.withValues(alpha: 0.03)),
                  border: Border.all(
                    color: onPressed != null
                        ? Colors.white.withValues(alpha: 0.15)
                        : Colors.white.withValues(alpha: 0.05),
                    width: 1.5,
                  ),
                  borderRadius: BorderRadius.circular(size / 2),
                ),
                child: Center(
                  child: isLoading
                      ? SizedBox(
                          width: iconSize * 0.6,
                          height: iconSize * 0.6,
                          child: const CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white70,
                          ),
                        )
                      : Icon(
                          icon,
                          size: iconSize,
                          color: color ??
                              (onPressed != null
                                  ? Colors.white70
                                  : Colors.white24),
                        ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ----------------------------- Lyric Model -----------------------------

class LyricLine {
  final Duration timestamp;
  final String text;

  LyricLine({required this.timestamp, required this.text});

  factory LyricLine.fromLRC(String line) {
    final regex = RegExp(r'\[(\d{2}):(\d{2})\.(\d{2})\]\s*(.*)');
    final match = regex.firstMatch(line);
    if (match != null) {
      final minutes = int.parse(match.group(1)!);
      final seconds = int.parse(match.group(2)!);
      final centiseconds = int.parse(match.group(3)!);
      final text = match.group(4)!.trim();
      final timestamp = Duration(
        minutes: minutes,
        seconds: seconds,
        milliseconds: centiseconds * 10,
      );
      return LyricLine(timestamp: timestamp, text: text);
    }
    return LyricLine(timestamp: Duration.zero, text: line.trim());
  }
}

class Lyrics {
  final List<LyricLine> lines;
  final String title;
  final String artist;
  final String album;
  final String? offset;

  Lyrics({
    required this.lines,
    this.title = '',
    this.artist = '',
    this.album = '',
    this.offset,
  });

  factory Lyrics.fromLRC(String lrcContent) {
    final lines = <LyricLine>[];
    String title = '';
    String artist = '';
    String album = '';
    String? offset;

    final lineList = lrcContent.split('\n');
    for (final line in lineList) {
      final trimmed = line.trim();
      if (trimmed.isEmpty) continue;

      if (trimmed.startsWith('[ti:')) {
        title = trimmed.substring(4, trimmed.length - 1).trim();
        continue;
      }
      if (trimmed.startsWith('[ar:')) {
        artist = trimmed.substring(4, trimmed.length - 1).trim();
        continue;
      }
      if (trimmed.startsWith('[al:')) {
        album = trimmed.substring(4, trimmed.length - 1).trim();
        continue;
      }
      if (trimmed.startsWith('[offset:')) {
        offset = trimmed.substring(8, trimmed.length - 1).trim();
        continue;
      }

      if (trimmed.contains(RegExp(r'\[\d{2}:\d{2}\.\d{2}\]'))) {
        final lyricLine = LyricLine.fromLRC(trimmed);
        if (lyricLine.text.isNotEmpty) {
          lines.add(lyricLine);
        }
      }
    }

    lines.sort((a, b) => a.timestamp.compareTo(b.timestamp));

    return Lyrics(
      lines: lines,
      title: title,
      artist: artist,
      album: album,
      offset: offset,
    );
  }

  int getCurrentLineIndex(Duration position) {
    if (lines.isEmpty) return -1;

    int index = -1;
    for (int i = 0; i < lines.length; i++) {
      if (lines[i].timestamp <= position) {
        index = i;
      } else {
        break;
      }
    }
    return index;
  }

  Duration? getNextLineTimestamp(int currentIndex) {
    if (currentIndex + 1 < lines.length) {
      return lines[currentIndex + 1].timestamp;
    }
    return null;
  }
}

// ----------------------------- Main App -----------------------------

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
    await windowManager.ensureInitialized();
    const size = Size(1020, 920);
    const minSize = Size(980, 720);
    await windowManager.setMinimumSize(minSize);
    await windowManager.setSize(size);
    await windowManager.center();
    await windowManager.setTitle('Aurora Sounds');
  }

  SystemChrome.setPreferredOrientations([
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);

  runApp(const AuroraMusicPlayer());
}

class AuroraMusicPlayer extends StatelessWidget {
  const AuroraMusicPlayer({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Aurora Sounds',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(useMaterial3: true).copyWith(
        scaffoldBackgroundColor: const Color(0xFF080A12),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFF7B71FF),
          secondary: Color(0xFF00D4FF),
          surface: Color(0xFF121424),
          surfaceContainerHighest: Color(0xFF1A1C2E),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: const Color(0xFF141626),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(
              color: Colors.white.withValues(alpha: 0.05),
            ),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: Color(0xFF7B71FF), width: 2),
          ),
          hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.3)),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        ),
        textTheme: const TextTheme(
          displayLarge: TextStyle(fontSize: 34, fontWeight: FontWeight.w700),
          displayMedium: TextStyle(fontSize: 26, fontWeight: FontWeight.w600),
          headlineLarge: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
          headlineMedium: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
          bodyLarge: TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
          bodyMedium: TextStyle(fontSize: 13, fontWeight: FontWeight.w400),
          labelLarge: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
          labelMedium: TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
        ),
        cardTheme: CardThemeData(
          color: Colors.white.withValues(alpha: 0.05),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: Colors.white.withValues(alpha: 0.06)),
          ),
        ),
        chipTheme: ChipThemeData(
          backgroundColor: Colors.white.withValues(alpha: 0.06),
          labelStyle:
              const TextStyle(fontSize: 11, fontWeight: FontWeight.w500),
          side: BorderSide(color: Colors.white.withValues(alpha: 0.08)),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
        snackBarTheme: const SnackBarThemeData(
          behavior: SnackBarBehavior.floating,
        ),
      ),
      home: const AuroraHomePage(),
    );
  }
}

// ----------------------------- Home Page -----------------------------

class AuroraHomePage extends StatefulWidget {
  const AuroraHomePage({super.key});

  @override
  State<AuroraHomePage> createState() => _AuroraHomePageState();
}

class _AuroraHomePageState extends State<AuroraHomePage>
    with TickerProviderStateMixin {
  final AudioPlayer _player = AudioPlayer();
  final List<AudioTrack> _playlist = [];
  List<AudioTrack> _visible = [];

  AudioTrack? _current;
  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;
  double _volume = 0.8;
  bool _playing = false;
  bool _loading = false;
  bool _shuffle = false;
  int _repeatMode = 0;
  bool _muted = false;
  bool _draggingFiles = false;
  bool _sidebarOpen = true;

  String _query = '';
  String _sort = 'Title';
  bool _ascending = true;

  bool _showWaveform = true;
  bool _showVisualEffects = true;
  double _visualIntensity = 1.0;
  bool _showLyrics = true;
  bool _autoPlay = true;

  bool _updateAvailable = false;
  Map<String, dynamic>? _updateInfo;
  bool _checkingUpdate = false;

  late final AnimationController _glow;
  late final Animation<double> _glowValue;

  final List<double> _waveData = List.generate(42, (index) => 0.0);
  late final AnimationController _waveController;

  Lyrics? _lyrics;
  int _currentLyricLine = -1;
  final ScrollController _lyricsScrollController = ScrollController();
  Timer? _lyricCheckTimer;

  final ScrollController _listScrollController = ScrollController();
  final TextEditingController _searchController = TextEditingController();

  static const Color _purple = Color(0xFF7B71FF);
  static const Color _cyan = Color(0xFF00D4FF);

  final List<Color> _artColors = const [
    Color(0xFF7B71FF),
    Color(0xFF00D4FF),
    Color(0xFFFF5C8A),
    Color(0xFFFFB347),
    Color(0xFF38C976),
    Color(0xFF00C9A7),
    Color(0xFFA66CFF),
    Color(0xFFFF6B6B),
  ];

  @override
  void initState() {
    super.initState();

    _glow = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat(reverse: true);
    _glowValue = Tween<double>(begin: 0.2, end: 0.6).animate(
      CurvedAnimation(parent: _glow, curve: Curves.easeInOut),
    );

    _waveController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 80),
    )..addListener(() {
        if (_playing && mounted) _updateWaveData();
      });
    _waveController.repeat();

    _player.setReleaseMode(ReleaseMode.stop);
    _player.setVolume(_volume);

    _player.onPositionChanged.listen((p) {
      if (mounted) {
        setState(() => _position = p);
      }
    });
    _player.onDurationChanged.listen((d) {
      if (mounted) setState(() => _duration = d);
    });
    _player.onPlayerComplete.listen((_) {
      if (!mounted) return;
      if (_repeatMode == 2 && _current != null) {
        _playTrack(_current!);
      } else if (_repeatMode == 1) {
        _next();
      } else {
        _next();
      }
    });

    _lyricCheckTimer =
        Timer.periodic(const Duration(milliseconds: 50), (timer) {
      if (_playing && _lyrics != null && _lyrics!.lines.isNotEmpty) {
        _updateCurrentLyricLine();
      }
    });

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await _loadSettings();
      await _loadPlaylist();
      _showFirstInstallGuide();

      // Check for updates after a delay
      await Future.delayed(const Duration(seconds: 3));
      await _checkForUpdates();
    });
  }

  @override
  void dispose() {
    _lyricCheckTimer?.cancel();
    _player.dispose();
    _glow.dispose();
    _waveController.dispose();
    _lyricsScrollController.dispose();
    _listScrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  // ----------------------------- Update Checker -----------------------------

  Future<void> _checkForUpdates() async {
    if (_checkingUpdate) return;

    setState(() => _checkingUpdate = true);

    try {
      final updateInfo = await UpdateChecker.checkForUpdate();
      if (updateInfo != null && mounted) {
        setState(() {
          _updateAvailable = true;
          _updateInfo = updateInfo;
          _checkingUpdate = false;
        });

        _showUpdateNotification(updateInfo);
      } else if (mounted) {
        setState(() => _checkingUpdate = false);
      }
    } catch (_) {
      if (mounted) setState(() => _checkingUpdate = false);
    }
  }

  void _showUpdateNotification(Map<String, dynamic> updateInfo) {
    final snack = SnackBar(
      behavior: SnackBarBehavior.floating,
      backgroundColor: const Color(0xFF1A1C2E).withValues(alpha: 0.95),
      elevation: 0,
      duration: const Duration(seconds: 8),
      margin: const EdgeInsets.fromLTRB(18, 0, 18, 18),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      content: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: const Color(0xFF7B71FF).withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(
              Icons.system_update_rounded,
              color: Color(0xFF7B71FF),
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Update Available v${updateInfo['version']}',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
                Text(
                  (updateInfo['body'] as String?)?.split('\n').first ??
                      'New version released!',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Colors.white54,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          MouseRegion(
            cursor: SystemMouseCursors.click,
            child: GestureDetector(
              onTap: () async {
                final url = updateInfo['url'] as String;
                if (await canLaunchUrl(Uri.parse(url))) {
                  await launchUrl(Uri.parse(url));
                }
              },
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFF7B71FF),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Text(
                  'Download',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 4),
          LiquidGlassIconButton(
            icon: Icons.close_rounded,
            size: 28,
            iconSize: 14,
            onPressed: () {
              ScaffoldMessenger.of(context).hideCurrentSnackBar();
              if (mounted) {
                setState(() => _updateAvailable = false);
              }
            },
            color: Colors.white38,
          ),
        ],
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Colors.white.withValues(alpha: 0.06)),
      ),
    );

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(snack);
  }

  // ----------------------------- First Install Guide -----------------------------

  Future<void> _showFirstInstallGuide() async {
    final prefs = await SharedPreferences.getInstance();
    final shown = prefs.getBool('aurora_first_install_guide') ?? false;
    if (shown || !mounted) return;

    await prefs.setBool('aurora_first_install_guide', true);
    await Future<void>.delayed(const Duration(milliseconds: 450));
    if (!mounted) return;

    _showSnackbar(
      title: '✨ Welcome to Aurora Sounds',
      message:
          'Add music with the + button or drag audio files directly into the app. '
          'Select any song and tap the ✎ button to edit metadata, lyrics, and cover art. '
          'The ☰ button toggles your library sidebar.',
      contentType: ContentType.help,
      seconds: 8,
    );
  }

  // ----------------------------- Lyric Management -----------------------------

  void _updateCurrentLyricLine() {
    if (_lyrics == null || _lyrics!.lines.isEmpty) {
      if (_currentLyricLine != -1) {
        setState(() => _currentLyricLine = -1);
      }
      return;
    }

    final currentIndex = _lyrics!.getCurrentLineIndex(_position);

    if (currentIndex != _currentLyricLine) {
      setState(() {
        _currentLyricLine = currentIndex;
        if (_lyricsScrollController.hasClients && currentIndex >= 0) {
          const lineHeight = 44.0;
          final targetOffset = currentIndex * lineHeight - 80;
          final maxOffset = _lyricsScrollController.position.maxScrollExtent;
          _lyricsScrollController.animateTo(
            targetOffset.clamp(0, maxOffset),
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeInOutCubic,
          );
        }
      });
    }
  }

  Future<void> _loadLyrics(AudioTrack track) async {
    if (!_showLyrics) return;

    _currentLyricLine = -1;

    try {
      if (track.lyrics.isNotEmpty) {
        if (track.lyrics.contains(RegExp(r'\[\d{2}:\d{2}\.\d{2}\]'))) {
          _lyrics = Lyrics.fromLRC(track.lyrics);
          if (mounted) setState(() {});
          return;
        }

        final audioPath = track.path;
        final directory = File(audioPath).parent.path;
        final fileName = track.name.replaceFirst(RegExp(r'\.[^.]+$'), '');
        final lrcPath = '$directory/$fileName.lrc';
        final lrcFile = File(lrcPath);

        if (await lrcFile.exists()) {
          final content = await lrcFile.readAsString();
          _lyrics = Lyrics.fromLRC(content);
          if (mounted) setState(() {});
          return;
        }

        _lyrics = Lyrics(lines: []);
        if (mounted) setState(() {});
      }
    } catch (_) {}
  }

  // ----------------------------- Settings Management -----------------------------

  Future<void> _saveSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setDouble('aurora_volume', _volume);
      await prefs.setBool('aurora_shuffle', _shuffle);
      await prefs.setInt('aurora_repeat_mode', _repeatMode);
      await prefs.setBool('aurora_muted', _muted);
      await prefs.setBool('aurora_sidebar_open', _sidebarOpen);
      await prefs.setString('aurora_sort', _sort);
      await prefs.setBool('aurora_ascending', _ascending);
      await prefs.setBool('aurora_show_waveform', _showWaveform);
      await prefs.setBool('aurora_show_visual_effects', _showVisualEffects);
      await prefs.setDouble('aurora_visual_intensity', _visualIntensity);
      await prefs.setBool('aurora_show_lyrics', _showLyrics);
      await prefs.setBool('aurora_auto_play', _autoPlay);
    } catch (_) {}
  }

  Future<void> _loadSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      setState(() {
        _volume = prefs.getDouble('aurora_volume') ?? 0.8;
        _shuffle = prefs.getBool('aurora_shuffle') ?? false;
        _repeatMode = prefs.getInt('aurora_repeat_mode') ?? 0;
        _muted = prefs.getBool('aurora_muted') ?? false;
        _sidebarOpen = prefs.getBool('aurora_sidebar_open') ?? true;
        _sort = prefs.getString('aurora_sort') ?? 'Title';
        _ascending = prefs.getBool('aurora_ascending') ?? true;
        _showWaveform = prefs.getBool('aurora_show_waveform') ?? true;
        _showVisualEffects =
            prefs.getBool('aurora_show_visual_effects') ?? true;
        _visualIntensity = prefs.getDouble('aurora_visual_intensity') ?? 1.0;
        _showLyrics = prefs.getBool('aurora_show_lyrics') ?? true;
        _autoPlay = prefs.getBool('aurora_auto_play') ?? true;
      });
      _player.setVolume(_muted ? 0 : _volume);
    } catch (_) {}
  }

  // ----------------------------- Playlist Management -----------------------------

  Future<void> _savePlaylist() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final paths = _playlist.map((t) => t.path).toList();
      await prefs.setStringList('aurora_playlist', paths);
    } catch (_) {}
  }

  Future<void> _loadPlaylist() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final paths = prefs.getStringList('aurora_playlist') ?? [];
      if (paths.isEmpty) return;

      setState(() => _loading = true);
      var loaded = 0;

      for (final path in paths) {
        final file = File(path);
        if (!await file.exists()) continue;
        if (_playlist.any((t) => t.path == path)) continue;

        final stat = await file.stat();
        final track = AudioTrack(
          path: path,
          name: path.split(Platform.pathSeparator).last,
          size: stat.size,
          dateAdded: DateTime.now(),
        );

        await _readMetadata(track);
        _playlist.add(track);
        loaded++;
      }

      // Apply filter and sort after playlist is fully loaded
      _applyFilterAndSort();

      if (_autoPlay && _current == null && _playlist.isNotEmpty) {
        await _playTrack(_playlist.first);
      }

      // Don't show popup for library restoration - it's silent
      if (loaded > 0) {
        // Only log, don't show notification
        debugPrint('Library restored: $loaded tracks');
      }
    } catch (_) {
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  // ----------------------------- Settings Dialog -----------------------------

  Future<void> _showSettingsDialog() async {
    await showDialog(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.75),
      builder: (_) => SettingsDialog(
        showWaveform: _showWaveform,
        showVisualEffects: _showVisualEffects,
        visualIntensity: _visualIntensity,
        showLyrics: _showLyrics,
        autoPlay: _autoPlay,
        onChanged: (
          showWaveform,
          showVisualEffects,
          visualIntensity,
          showLyrics,
          autoPlay,
        ) {
          setState(() {
            _showWaveform = showWaveform;
            _showVisualEffects = showVisualEffects;
            _visualIntensity = visualIntensity;
            _showLyrics = showLyrics;
            _autoPlay = autoPlay;
          });
          _saveSettings();
          if (_showLyrics && _current != null) {
            _loadLyrics(_current!);
          }
        },
      ),
    );
  }

  // ----------------------------- Waveform -----------------------------

  void _updateWaveData() {
    if (!_playing || !_showWaveform) return;
    final random = Random();
    setState(() {
      for (int i = 0; i < _waveData.length; i++) {
        final baseValue =
            sin(_position.inMilliseconds / 1200 + i * 0.35) * 0.5 + 0.5;
        final randomValue = random.nextDouble() * 0.2;
        _waveData[i] = (baseValue * 0.8 + randomValue * 0.2).clamp(0.05, 1.0) *
            _visualIntensity;
      }
    });
  }

  Widget _buildWaveform() {
    if (!_showWaveform) {
      return Container(
        height: 56,
        alignment: Alignment.center,
        child: Text(
          _current != null ? '🎵 ${_current!.title}' : '🎵 Ready to Play',
          style: context.bodyLarge.copyWith(color: Colors.white38),
        ),
      );
    }

    if (!_playing) {
      final index =
          _current == null ? 0 : _playlist.indexOf(_current!).clamp(0, 999);
      final c1 = _artColors[index % _artColors.length];
      final c2 = _artColors[(index + 1) % _artColors.length];

      return SizedBox(
        height: 56,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: List.generate(_waveData.length, (i) {
            final height = 14.0 + (i % 5) * 3;
            return Container(
              margin: const EdgeInsets.symmetric(horizontal: 2),
              width: 4,
              height: height,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  colors: [
                    c1.withValues(alpha: 0.3),
                    c2.withValues(alpha: 0.3),
                  ],
                ),
                borderRadius: BorderRadius.circular(2),
              ),
            );
          }),
        ),
      );
    }

    final index =
        _current == null ? 0 : _playlist.indexOf(_current!).clamp(0, 999);
    final c1 = _artColors[index % _artColors.length];
    final c2 = _artColors[(index + 1) % _artColors.length];

    return SizedBox(
      height: 56,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: List.generate(_waveData.length, (i) {
          final height = _waveData[i] * 48;
          return AnimatedContainer(
            duration: const Duration(milliseconds: 80),
            margin: const EdgeInsets.symmetric(horizontal: 2),
            width: 4,
            height: height.clamp(3, 52),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.bottomCenter,
                end: Alignment.topCenter,
                colors: [c1, c2],
              ),
              borderRadius: BorderRadius.circular(2),
              boxShadow: _showVisualEffects
                  ? [
                      BoxShadow(
                        color: c1.withValues(alpha: 0.25),
                        blurRadius: 8,
                      ),
                    ]
                  : null,
            ),
          );
        }),
      ),
    );
  }

  // ----------------------------- File Management -----------------------------

  Future<void> _pickAudioFiles() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        allowMultiple: true,
        type: FileType.audio,
        dialogTitle: 'Select Music Files',
      );

      if (result == null) return;

      await _addPaths(
        result.files.where((f) => f.path != null).map((f) => f.path!).toList(),
      );
    } catch (e) {
      _showSnackbar(
        title: '❌ Import Failed',
        message: '$e',
        contentType: ContentType.failure,
      );
    }
  }

  Future<void> _handleDrop(DropDoneDetails details) async {
    final paths = <String>[];

    for (final item in details.files) {
      final path = item.path;
      if (path.isNotEmpty) paths.add(path);
    }

    await _addPaths(paths);
  }

  Future<void> _addPaths(List<String> paths) async {
    if (paths.isEmpty) return;

    setState(() => _loading = true);
    var added = 0;

    try {
      for (final raw in paths) {
        final path = raw.replaceAll('\\', '/');
        final file = File(path);
        if (!await file.exists()) continue;
        if (!_isAudio(path)) continue;
        if (_playlist.any((t) => t.path == path)) continue;

        final stat = await file.stat();
        final track = AudioTrack(
          path: path,
          name: path.split(Platform.pathSeparator).last,
          size: stat.size,
          dateAdded: DateTime.now(),
        );

        await _readMetadata(track);
        _playlist.add(track);
        added++;
      }

      _applyFilterAndSort();
      _savePlaylist();

      if (_autoPlay && _current == null && _playlist.isNotEmpty) {
        await _playTrack(_playlist.first);
      }

      if (added > 0) {
        _showMiniSnackbar(
          title: '$added track${added == 1 ? '' : 's'} added ✅',
          message: '',
        );
      }
    } catch (e) {
      _showSnackbar(
        title: '❌ Import Error',
        message: '$e',
        contentType: ContentType.failure,
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  bool _isAudio(String path) {
    const extensions = {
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
    final lower = path.toLowerCase();
    final dot = lower.lastIndexOf('.');
    return dot >= 0 && extensions.contains(lower.substring(dot + 1));
  }

  // ----------------------------- Metadata -----------------------------

  Future<void> _readMetadata(AudioTrack track) async {
    try {
      if (!TagLibFile.isSupported) return;
      final file = TagLibFile.open(track.path);
      if (file == null) return;

      try {
        track.title = _clean(file.title, _filenameTitle(track.name));
        track.artist = _clean(file.artist, _filenameArtist(track.name));
        track.album = _clean(file.album, 'Unknown Album');
        track.genre = _clean(file.genre, 'Unknown Genre');
        track.year = file.year;
        track.track = file.track;
        track.comment = _clean(file.comment, '');

        final props = file.properties;
        track.albumArtist = _property(props, [TagProperties.albumArtist]);
        track.composer = _property(props, [TagProperties.composer]);
        final lyricsText = _property(
            props, [TagProperties.lyrics, 'LYRICS', 'UNSYNCEDLYRICS']);
        if (lyricsText.isNotEmpty) {
          track.lyrics = lyricsText;
        }
        track.language = _property(props, const ['LANGUAGE']);
        track.country = _property(props, const ['COUNTRY']);
        track.quality = _property(props, const ['QUALITY']);

        if (file.hasCover) {
          track.albumArt = file.coverData;
          track.coverMime = file.coverMimeType!;
        }

        track.format = file.format!;
        track.duration = file.duration;
        track.bitrate = file.bitrate;
        track.sampleRate = file.sampleRate;
        track.channels = file.channels;
      } finally {
        file.close();
      }
    } catch (_) {}
  }

  String _property(Map<String, List<String>> props, List<String> keys) {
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

  String _clean(String? value, String fallback) {
    final text = value?.trim() ?? '';
    return text.isEmpty ? fallback : text;
  }

  String _filenameArtist(String name) {
    final base = name.replaceFirst(RegExp(r'\.[^.]+$'), '');
    final parts = base.split(' - ');
    return parts.length > 1 ? parts.first.trim() : 'Unknown Artist';
  }

  String _filenameTitle(String name) {
    final base = name.replaceFirst(RegExp(r'\.[^.]+$'), '');
    final parts = base.split(' - ');
    return parts.length > 1 ? parts.sublist(1).join(' - ').trim() : base.trim();
  }

  // ----------------------------- Track Management -----------------------------

  Future<void> _editTrack(AudioTrack track) async {
    final edited = await showDialog<bool>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.75),
      builder: (_) => MetadataEditorDialog(
        track: track,
        onBeforeWrite: () => _releaseFileLock(track),
        onAfterWrite: (snapshot) => _restorePlayback(track, snapshot),
      ),
    );

    if (edited == true) {
      await _readMetadata(track);
      if (mounted) {
        setState(() {});
        _applyFilterAndSort();
        _savePlaylist();
        if (_current == track) {
          _loadLyrics(track);
        }
        _showSnackbar(
          title: '💾 Metadata Saved',
          message: 'Audio file metadata updated successfully.',
          contentType: ContentType.success,
        );
      }
    }
  }

  Future<(Duration, bool)?> _releaseFileLock(AudioTrack track) async {
    if (_current != track) return null;
    final snapshot = (_position, _playing);
    await _player.stop();
    await Future.delayed(const Duration(milliseconds: 300));
    return snapshot;
  }

  Future<void> _restorePlayback(
    AudioTrack track,
    (Duration, bool)? snapshot,
  ) async {
    if (snapshot == null) return;
    final (position, wasPlaying) = snapshot;

    try {
      await _player.play(DeviceFileSource(track.path));
      await _player.setVolume(_muted ? 0 : _volume);
      await _player.seek(position);
      if (!wasPlaying) {
        await _player.pause();
      }
    } catch (_) {}

    if (mounted) {
      setState(() {
        _current = track;
        _playing = wasPlaying;
        _position = position;
      });
    }
  }

  Future<void> _playTrack(AudioTrack track) async {
    try {
      if (!await File(track.path).exists()) {
        _showSnackbar(
          title: '❌ File Not Found',
          message: track.path,
          contentType: ContentType.failure,
        );
        return;
      }

      setState(() {
        _current = track;
        _loading = true;
        _playing = false;
        _currentLyricLine = -1;
        _lyrics = null;
      });

      await _loadLyrics(track);

      await _player.stop();
      await _player.play(DeviceFileSource(track.path));
      await _player.setVolume(_muted ? 0 : _volume);

      if (mounted) {
        setState(() {
          _loading = false;
          _playing = true;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _loading = false;
          _playing = false;
        });
        _showSnackbar(
          title: '❌ Playback Error',
          message: '$e',
          contentType: ContentType.failure,
        );
      }
    }
  }

  Future<void> _togglePlay() async {
    if (_current == null) {
      if (_playlist.isEmpty) {
        await _pickAudioFiles();
      } else {
        await _playTrack(_playlist.first);
      }
      return;
    }

    if (_playing) {
      await _player.pause();
      if (mounted) setState(() => _playing = false);
    } else {
      await _player.resume();
      if (mounted) setState(() => _playing = true);
    }
  }

  void _next() {
    if (_visible.isEmpty || _current == null) return;
    var index = _visible.indexOf(_current!);
    if (index < 0) index = 0;
    final next = _shuffle
        ? Random().nextInt(_visible.length)
        : (index + 1) % _visible.length;
    _playTrack(_visible[next]);
  }

  void _previous() {
    if (_visible.isEmpty || _current == null) return;
    var index = _visible.indexOf(_current!);
    if (index < 0) index = 0;
    final previous = _shuffle
        ? Random().nextInt(_visible.length)
        : (index - 1 + _visible.length) % _visible.length;
    _playTrack(_visible[previous]);
  }

  void _cycleRepeat() {
    setState(() {
      _repeatMode = (_repeatMode + 1) % 3;
    });
    _saveSettings();
  }

  void _removeTrack(AudioTrack track) {
    if (_current == track) {
      _player.stop();
      _current = null;
      _playing = false;
      _position = Duration.zero;
      _duration = Duration.zero;
      _lyrics = null;
    }

    setState(() => _playlist.remove(track));
    _applyFilterAndSort();
    _savePlaylist();
  }

  Future<void> _clearPlaylist() async {
    await _player.stop();
    setState(() {
      _playlist.clear();
      _visible.clear();
      _current = null;
      _playing = false;
      _position = Duration.zero;
      _duration = Duration.zero;
      _lyrics = null;
    });
    _savePlaylist();
  }

  // ----------------------------- Filter & Sort -----------------------------

  void _applyFilterAndSort() {
    var list = _playlist.where((track) {
      final q = _query.trim().toLowerCase();
      if (q.isEmpty) return true;
      return [
        track.title,
        track.artist,
        track.album,
        track.genre,
        track.lyrics,
      ].any((value) => value.toLowerCase().contains(q));
    }).toList();

    int compare(AudioTrack a, AudioTrack b) {
      switch (_sort) {
        case 'Artist':
          return a.artist.toLowerCase().compareTo(b.artist.toLowerCase());
        case 'Album':
          return a.album.toLowerCase().compareTo(b.album.toLowerCase());
        case 'Genre':
          return a.genre.toLowerCase().compareTo(b.genre.toLowerCase());
        case 'Date':
          return a.dateAdded.compareTo(b.dateAdded);
        case 'Size':
          return a.size.compareTo(b.size);
        default:
          return a.title.toLowerCase().compareTo(b.title.toLowerCase());
      }
    }

    list.sort(compare);
    if (!_ascending) list = list.reversed.toList();

    setState(() => _visible = list);
  }

  void _clearSearch() {
    setState(() {
      _query = '';
      _searchController.clear();
      _applyFilterAndSort();
    });
  }

  // ----------------------------- Snackbars -----------------------------

  void _showSnackbar({
    required String title,
    required String message,
    required ContentType contentType,
    int seconds = 4,
  }) {
    if (!mounted) return;

    final snack = SnackBar(
      behavior: SnackBarBehavior.floating,
      backgroundColor: Colors.transparent,
      elevation: 0,
      duration: Duration(seconds: seconds),
      margin: const EdgeInsets.fromLTRB(18, 0, 18, 18),
      content: AwesomeSnackbarContent(
        title: title,
        message: message,
        contentType: contentType,
        inMaterialBanner: false,
      ),
    );

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(snack);
  }

  void _showMiniSnackbar({
    required String title,
    required String message,
  }) {
    if (!mounted) return;

    final snack = SnackBar(
      behavior: SnackBarBehavior.floating,
      backgroundColor: const Color(0xFF1A1C2E).withValues(alpha: 0.9),
      elevation: 0,
      duration: const Duration(seconds: 2),
      margin: const EdgeInsets.fromLTRB(18, 0, 18, 18),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      content: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.check_circle, color: Color(0xFF7B71FF), size: 18),
          const SizedBox(width: 8),
          Text(
            title,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: Colors.white,
            ),
          ),
          if (message.isNotEmpty) ...[
            const SizedBox(width: 4),
            Text(
              message,
              style: const TextStyle(
                fontSize: 12,
                color: Colors.white54,
              ),
            ),
          ],
        ],
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(color: Colors.white.withValues(alpha: 0.06)),
      ),
    );

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(snack);
  }

  // ----------------------------- Helpers -----------------------------

  String _formatDuration(Duration d) {
    final mm = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final ss = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    final hh = d.inHours;
    return hh > 0 ? '$hh:$mm:$ss' : '$mm:$ss';
  }

  String _formatBytes(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    if (bytes < 1024 * 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB';
  }

  // ----------------------------- UI Components -----------------------------

  Widget _art(AudioTrack? track, {double size = 220}) {
    final index = track == null ? 0 : _playlist.indexOf(track).clamp(0, 999);
    final c1 = _artColors[index % _artColors.length];
    final c2 = _artColors[(index + 1) % _artColors.length];

    return AnimatedBuilder(
      animation: _glowValue,
      builder: (context, _) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(28),
          gradient: LinearGradient(
            colors: [c1, c2],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          boxShadow: _showVisualEffects && _playing
              ? [
                  BoxShadow(
                    color: c1.withValues(alpha: _glowValue.value * 0.6),
                    blurRadius: 50 * _visualIntensity,
                    spreadRadius: 8 * _visualIntensity,
                  ),
                  BoxShadow(
                    color: c2.withValues(alpha: _glowValue.value * 0.3),
                    blurRadius: 30 * _visualIntensity,
                    spreadRadius: 4 * _visualIntensity,
                  ),
                ]
              : [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.3),
                    blurRadius: 20,
                    spreadRadius: 0,
                  ),
                ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(28),
          child: track?.albumArt != null
              ? Image.memory(track!.albumArt!, fit: BoxFit.cover)
              : Center(
                  child: Icon(
                    Icons.music_note_rounded,
                    size: 80,
                    color: Colors.white.withValues(alpha: 0.6),
                  ),
                ),
        ),
      ),
    );
  }

  Widget _playlistRow(AudioTrack track, int index) {
    final current = identical(track, _current);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: LiquidGlassContainer(
        padding: EdgeInsets.zero,
        borderRadius: 14,
        blur: 20,
        borderWidth: current ? 2 : 1,
        borderColor: current
            ? const Color(0xFF7B71FF).withValues(alpha: 0.4)
            : Colors.white.withValues(alpha: 0.06),
        backgroundColor: current
            ? const Color(0xFF7B71FF).withValues(alpha: 0.1)
            : Colors.white.withValues(alpha: 0.03),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(14),
          clipBehavior: Clip.antiAlias,
          child: ListTile(
            dense: false,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            onTap: () => _playTrack(track),
            leading: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: track.albumArt != null
                  ? Image.memory(
                      track.albumArt!,
                      width: 44,
                      height: 44,
                      fit: BoxFit.cover,
                    )
                  : Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            _artColors[index % _artColors.length],
                            _artColors[(index + 1) % _artColors.length],
                          ],
                        ),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Center(
                        child: Text(
                          '${index + 1}',
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                            color: Colors.white70,
                          ),
                        ),
                      ),
                    ),
            ),
            title: Text(
              track.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.headlineMedium.copyWith(
                color: current ? _purple : Colors.white,
                fontWeight: current ? FontWeight.w700 : FontWeight.w500,
                fontSize: current ? 15 : 14,
              ),
            ),
            subtitle: Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                '${track.artist} • ${track.genre}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.bodySmall,
              ),
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                LiquidGlassIconButton(
                  icon: Icons.edit_outlined,
                  size: 34,
                  iconSize: 15,
                  onPressed: () => _editTrack(track),
                  color: Colors.white54,
                ),
                const SizedBox(width: 4),
                LiquidGlassIconButton(
                  icon: Icons.close_rounded,
                  size: 34,
                  iconSize: 15,
                  onPressed: () => _removeTrack(track),
                  color: Colors.white30,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _sidebar() {
    return ClipRect(
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeInOutCubic,
        width: _sidebarOpen ? 380 : 0,
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.2),
          border: Border(
            right: BorderSide(
              color: Colors.white.withValues(alpha: 0.06),
              width: 1,
            ),
          ),
        ),
        child: _sidebarOpen
            ? SizedBox(
                width: 380,
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 16, 8, 10),
                      child: Row(
                        children: [
                          const LiquidGlassContainer(
                            padding: EdgeInsets.all(8),
                            borderRadius: 10,
                            blur: 20,
                            child: Icon(
                              Icons.music_note_rounded,
                              color: _purple,
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Text(
                            'AURORA',
                            style: context.headlineLarge.copyWith(
                              letterSpacing: 2.5,
                              fontSize: 18,
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const Spacer(),
                          LiquidGlassIconButton(
                            icon: Icons.add_rounded,
                            onPressed: _pickAudioFiles,
                            size: 38,
                            iconSize: 20,
                            tooltip: 'Add Music',
                          ),
                          const SizedBox(width: 4),
                          LiquidGlassIconButton(
                            icon: Icons.tune_rounded,
                            onPressed: _showSettingsDialog,
                            size: 38,
                            iconSize: 20,
                            tooltip: 'Settings',
                          ),
                          const SizedBox(width: 4),
                          LiquidGlassIconButton(
                            icon: Icons.delete_outline_rounded,
                            onPressed:
                                _playlist.isEmpty ? null : _clearPlaylist,
                            size: 38,
                            iconSize: 20,
                            tooltip: 'Clear Playlist',
                            color: _playlist.isEmpty
                                ? Colors.white24
                                : Colors.red.shade300,
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      child: TextField(
                        controller: _searchController,
                        onChanged: (value) {
                          _query = value;
                          _applyFilterAndSort();
                        },
                        decoration: InputDecoration(
                          hintText: 'Search music...',
                          hintStyle: context.bodyMedium.copyWith(
                            color: Colors.white.withValues(alpha: 0.3),
                          ),
                          prefixIcon: Icon(
                            Icons.search_rounded,
                            size: 20,
                            color: Colors.white.withValues(alpha: 0.4),
                          ),
                          suffixIcon: _query.isNotEmpty
                              ? IconButton(
                                  icon: Icon(
                                    Icons.close_rounded,
                                    size: 18,
                                    color: Colors.white.withValues(alpha: 0.5),
                                  ),
                                  onPressed: _clearSearch,
                                  splashRadius: 18,
                                )
                              : null,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.sort_rounded,
                            size: 16,
                            color: Colors.white38,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: DropdownButtonHideUnderline(
                              child: DropdownButton<String>(
                                isExpanded: true,
                                value: _sort,
                                dropdownColor: const Color(0xFF191B2E),
                                items: const [
                                  DropdownMenuItem(
                                      value: 'Title', child: Text('Title')),
                                  DropdownMenuItem(
                                      value: 'Artist', child: Text('Artist')),
                                  DropdownMenuItem(
                                      value: 'Album', child: Text('Album')),
                                  DropdownMenuItem(
                                      value: 'Genre', child: Text('Genre')),
                                  DropdownMenuItem(
                                      value: 'Date', child: Text('Date Added')),
                                  DropdownMenuItem(
                                      value: 'Size', child: Text('File Size')),
                                ],
                                onChanged: (value) {
                                  if (value == null) return;
                                  _sort = value;
                                  _applyFilterAndSort();
                                  _saveSettings();
                                },
                              ),
                            ),
                          ),
                          LiquidGlassIconButton(
                            icon: _ascending
                                ? Icons.arrow_upward_rounded
                                : Icons.arrow_downward_rounded,
                            size: 32,
                            iconSize: 15,
                            onPressed: () {
                              _ascending = !_ascending;
                              _applyFilterAndSort();
                              _saveSettings();
                            },
                            color: Colors.white54,
                          ),
                        ],
                      ),
                    ),
                    const Divider(
                      height: 1,
                      color: Color(0x1AFFFFFF),
                    ),
                    Expanded(
                      child: _visible.isEmpty
                          ? Center(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const LiquidGlassContainer(
                                    padding: EdgeInsets.all(24),
                                    borderRadius: 20,
                                    blur: 30,
                                    child: Icon(
                                      Icons.library_music_outlined,
                                      size: 56,
                                      color: Colors.white24,
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                  Text(
                                    _playlist.isEmpty
                                        ? 'Your Library is Empty'
                                        : 'No matches found',
                                    style: context.headlineMedium.copyWith(
                                      color: Colors.white54,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    _playlist.isEmpty
                                        ? 'Drop music here or press + to add'
                                        : 'Try adjusting your search terms',
                                    style: context.bodyMedium.copyWith(
                                      color: Colors.white30,
                                    ),
                                  ),
                                ],
                              ),
                            )
                          : ListView.builder(
                              controller: _listScrollController,
                              padding: const EdgeInsets.symmetric(
                                vertical: 6,
                                horizontal: 4,
                              ),
                              itemCount: _visible.length,
                              itemBuilder: (_, i) =>
                                  _playlistRow(_visible[i], i),
                              physics: const BouncingScrollPhysics(),
                            ),
                    ),
                    if (_playlist.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 8),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              '${_playlist.length} tracks',
                              style: context.labelSmall,
                            ),
                            Text(
                              _formatBytes(
                                _playlist.fold(0, (sum, t) => sum + t.size),
                              ),
                              style: context.labelSmall,
                            ),
                          ],
                        ),
                      ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 8),
                      decoration: BoxDecoration(
                        border: Border(
                          top: BorderSide(
                            color: Colors.white.withValues(alpha: 0.05),
                          ),
                        ),
                      ),
                      child: Column(
                        children: [
                          // Update status
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              LiquidGlassIconButton(
                                icon: _checkingUpdate
                                    ? Icons.hourglass_top_rounded
                                    : (_updateAvailable
                                        ? Icons.system_update_rounded
                                        : Icons.check_circle_rounded),
                                size: 28,
                                iconSize: 14,
                                onPressed:
                                    _checkingUpdate ? null : _checkForUpdates,
                                color: _updateAvailable
                                    ? _purple
                                    : (_checkingUpdate
                                        ? Colors.white38
                                        : Colors.white38),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                _checkingUpdate
                                    ? 'Checking...'
                                    : (_updateAvailable
                                        ? 'Update available!'
                                        : 'Up to date'),
                                style: context.labelSmall.copyWith(
                                  color: _updateAvailable
                                      ? _purple
                                      : Colors.white38,
                                  fontWeight: _updateAvailable
                                      ? FontWeight.w600
                                      : FontWeight.w400,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(
                                Icons.code_rounded,
                                size: 12,
                                color: Colors.white38,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                'v${UpdateChecker.currentVersion}',
                                style: context.labelSmall.copyWith(
                                  color: Colors.white38,
                                ),
                              ),
                              const SizedBox(width: 4),
                              MouseRegion(
                                cursor: SystemMouseCursors.click,
                                child: GestureDetector(
                                  onTap: () async {
                                    const url =
                                        'https://github.com/${UpdateChecker.repoOwner}';
                                    if (await canLaunchUrl(Uri.parse(url))) {
                                      await launchUrl(Uri.parse(url));
                                    }
                                  },
                                  child: Text(
                                    'GitHub',
                                    style: context.labelSmall.copyWith(
                                      color: _purple,
                                      decoration: TextDecoration.underline,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(
                                Icons.favorite_rounded,
                                size: 12,
                                color: Colors.red,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                'Support Aurora',
                                style: context.labelSmall.copyWith(
                                  color: Colors.white54,
                                ),
                              ),
                              const SizedBox(width: 4),
                              _donationChip(
                                'TRX',
                                const Color(0xFFFF0013),
                                'https://tronscan.org/#/address/TYJEV6ttaMqphxZH36CpMCoGn887RMB43r',
                              ),

                              _donationChip(
                                'USDT (TRC20)',
                                const Color(0xFF26A17B),
                                'https://tronscan.org/#/address/TYJEV6ttaMqphxZH36CpMCoGn887RMB43r',
                              ),
                              _donationChip('BTC', const Color(0xFFF7931A),
                                  'https://blockchair.com/bitcoin/address/bc1qny7h6t65mpk8qxrhgpen5p08czjhjxcqujcjkg'),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              )
            : const SizedBox.shrink(),
      ),
    );
  }

  Widget _donationChip(String label, Color color, String url) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: () async {
          if (await canLaunchUrl(Uri.parse(url))) {
            await launchUrl(Uri.parse(url));
          }
        },
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 2),
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(4),
            color: color.withValues(alpha: 0.15),
          ),
          child: Text(
            label,
            style: context.labelSmall.copyWith(
              color: color,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }

  Widget _dropZone(Widget child) {
    return DropTarget(
      onDragEntered: (_) {
        if (mounted) setState(() => _draggingFiles = true);
      },
      onDragExited: (_) {
        if (mounted) setState(() => _draggingFiles = false);
      },
      onDragDone: (details) async {
        if (mounted) setState(() => _draggingFiles = false);
        await _handleDrop(details);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOutCubic,
        decoration: BoxDecoration(
          border: Border.all(
            color: _draggingFiles ? _cyan : Colors.transparent,
            width: _draggingFiles ? 2 : 0,
          ),
          borderRadius: BorderRadius.circular(24),
          color: _draggingFiles
              ? _cyan.withValues(alpha: 0.05)
              : Colors.transparent,
        ),
        child: child,
      ),
    );
  }

  Widget _buildLyrics() {
    if (_current == null || _current!.lyrics.isEmpty || !_showLyrics) {
      return const SizedBox.shrink();
    }

    final lyrics = _lyrics;

    if (lyrics == null || lyrics.lines.isEmpty) {
      return Padding(
        padding: const EdgeInsets.only(top: 16),
        child: LiquidGlassContainer(
          padding: const EdgeInsets.all(16),
          borderRadius: 16,
          blur: 30,
          height: 180,
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: Text(
              _current!.lyrics,
              style: context.bodyMedium.copyWith(height: 1.8),
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
    }

    final lines = lyrics.lines;

    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: LiquidGlassContainer(
        padding: const EdgeInsets.all(16),
        borderRadius: 16,
        blur: 30,
        height: 180,
        borderColor: _purple.withValues(alpha: 0.1),
        child: Scrollbar(
          thumbVisibility: true,
          child: ListView.builder(
            controller: _lyricsScrollController,
            itemCount: lines.length,
            physics: const BouncingScrollPhysics(),
            itemBuilder: (context, index) {
              final line = lines[index].text;
              if (line.isEmpty) return const SizedBox(height: 4);

              final isCurrent = index == _currentLyricLine;
              final hasTimestamp = lines[index].timestamp != Duration.zero;

              return AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                padding: const EdgeInsets.symmetric(
                  vertical: 4,
                  horizontal: 8,
                ),
                decoration: BoxDecoration(
                  color: isCurrent
                      ? _purple.withValues(alpha: 0.15)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: isCurrent
                        ? _purple.withValues(alpha: 0.2)
                        : Colors.transparent,
                    width: 1,
                  ),
                ),
                child: Row(
                  children: [
                    if (hasTimestamp) ...[
                      Text(
                        '[${_formatDuration(lines[index].timestamp)}]',
                        style: context.labelSmall.copyWith(
                          color: Colors.white38,
                        ),
                      ),
                      const SizedBox(width: 8),
                    ],
                    Expanded(
                      child: Text(
                        line,
                        style: TextStyle(
                          fontSize: isCurrent ? 15 : 13,
                          color: isCurrent ? _purple : Colors.white70,
                          fontWeight:
                              isCurrent ? FontWeight.w700 : FontWeight.w400,
                          letterSpacing: isCurrent ? 0.3 : 0,
                          height: 1.6,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _playerArea() {
    final track = _current;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Row(
            children: [
              LiquidGlassIconButton(
                icon:
                    _sidebarOpen ? Icons.menu_open_rounded : Icons.menu_rounded,
                size: 40,
                iconSize: 22,
                onPressed: () {
                  setState(() => _sidebarOpen = !_sidebarOpen);
                  _saveSettings();
                },
                color: Colors.white70,
              ),
              const Spacer(),
              if (_loading)
                const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: Color(0xFF7B71FF),
                  ),
                ),
            ],
          ),
        ),
        Expanded(
          child: Center(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 800),
                child: Column(
                  children: [
                    _art(track),
                    const SizedBox(height: 20),
                    Text(
                      track?.title ?? 'No Track Selected',
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: context.displayMedium,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      track == null
                          ? 'Drop music into Aurora to start'
                          : '${track.artist} • ${track.album}',
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.bodyMedium,
                    ),
                    if (track != null) ...[
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          if (track.genre.isNotEmpty) _chip(track.genre),
                          if (track.year > 0) _chip('${track.year}'),
                          if (track.format.isNotEmpty)
                            _chip(track.format.toUpperCase()),
                          if (track.bitrate > 0) _chip('${track.bitrate} kbps'),
                        ],
                      ),
                    ],
                    _buildLyrics(),
                    const SizedBox(height: 20),
                    _buildWaveform(),
                    const SizedBox(height: 12),
                    if (track != null)
                      _progress()
                    else
                      const SizedBox(height: 50),
                    const SizedBox(height: 8),
                    _controls(),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _chip(String text) => Chip(
        label: Text(
          text,
          style: context.labelSmall.copyWith(
            color: Colors.white70,
          ),
        ),
        visualDensity: VisualDensity.compact,
        side: BorderSide(color: Colors.white.withValues(alpha: 0.06)),
        backgroundColor: Colors.white.withValues(alpha: 0.05),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 0),
      );

  Widget _progress() {
    final max = _duration.inMilliseconds <= 0
        ? 1.0
        : _duration.inMilliseconds.toDouble();
    final value = _position.inMilliseconds.clamp(0, max.toInt()).toDouble();

    return Row(
      children: [
        Text(
          _formatDuration(_position),
          style: context.labelMedium.copyWith(
            color: Colors.white70,
            fontWeight: FontWeight.w500,
          ),
        ),
        Expanded(
          child: SliderTheme(
            data: SliderTheme.of(context).copyWith(
              activeTrackColor: _purple,
              inactiveTrackColor: Colors.white.withValues(alpha: 0.12),
              thumbColor: _purple,
              overlayColor: _purple.withValues(alpha: 0.2),
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
              trackHeight: 3,
            ),
            child: Slider(
              value: value,
              min: 0,
              max: max,
              onChanged: (v) => _player.seek(Duration(milliseconds: v.round())),
            ),
          ),
        ),
        Text(
          _formatDuration(_duration),
          style: context.labelMedium.copyWith(
            color: Colors.white70,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Widget _controls() {
    final hasPlaylist = _playlist.isNotEmpty;
    final hasCurrent = _current != null;

    IconData repeatIcon;
    Color repeatColor;

    switch (_repeatMode) {
      case 0:
        repeatIcon = Icons.repeat_rounded;
        repeatColor = Colors.white54;
        break;
      case 1:
        repeatIcon = Icons.repeat_rounded;
        repeatColor = _purple;
        break;
      case 2:
        repeatIcon = Icons.repeat_one_rounded;
        repeatColor = _purple;
        break;
      default:
        repeatIcon = Icons.repeat_rounded;
        repeatColor = Colors.white54;
    }

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        LiquidGlassIconButton(
          icon: Icons.shuffle_rounded,
          size: 40,
          iconSize: 20,
          onPressed: hasPlaylist
              ? () {
                  setState(() => _shuffle = !_shuffle);
                  _saveSettings();
                }
              : null,
          color: hasPlaylist
              ? (_shuffle ? _purple : Colors.white70)
              : Colors.white24,
        ),
        const SizedBox(width: 4),
        LiquidGlassIconButton(
          icon: Icons.skip_previous_rounded,
          size: 44,
          iconSize: 28,
          onPressed: hasCurrent && hasPlaylist ? _previous : null,
          color: hasCurrent && hasPlaylist ? Colors.white70 : Colors.white24,
        ),
        const SizedBox(width: 6),
        Container(
          width: 60,
          height: 60,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: hasPlaylist
                ? const LinearGradient(
                    colors: [Color(0xFF7B71FF), Color(0xFF00D4FF)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  )
                : LinearGradient(
                    colors: [
                      Colors.white.withValues(alpha: 0.1),
                      Colors.white.withValues(alpha: 0.05),
                    ],
                  ),
            boxShadow: hasPlaylist && _playing
                ? [
                    BoxShadow(
                      color: const Color(0xFF7B71FF).withValues(alpha: 0.3),
                      blurRadius: 20,
                      spreadRadius: 0,
                    ),
                  ]
                : null,
          ),
          child: Material(
            color: Colors.transparent,
            shape: const CircleBorder(),
            child: InkWell(
              onTap: _togglePlay,
              borderRadius: BorderRadius.circular(30),
              child: Center(
                child: Icon(
                  _playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                  size: 32,
                  color: hasPlaylist ? Colors.white : Colors.white38,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 6),
        LiquidGlassIconButton(
          icon: Icons.skip_next_rounded,
          size: 44,
          iconSize: 28,
          onPressed: hasCurrent && hasPlaylist ? _next : null,
          color: hasCurrent && hasPlaylist ? Colors.white70 : Colors.white24,
        ),
        const SizedBox(width: 4),
        LiquidGlassIconButton(
          icon: repeatIcon,
          size: 40,
          iconSize: 20,
          onPressed: hasPlaylist ? _cycleRepeat : null,
          color: hasPlaylist ? repeatColor : Colors.white24,
        ),
        const SizedBox(width: 12),
        SizedBox(
          width: 140,
          child: Row(
            children: [
              LiquidGlassIconButton(
                icon: (_muted || _volume <= 0)
                    ? Icons.volume_off_rounded
                    : Icons.volume_up_rounded,
                size: 34,
                iconSize: 16,
                onPressed: hasPlaylist
                    ? () {
                        setState(() => _muted = !_muted);
                        _player.setVolume(_muted ? 0 : _volume);
                        _saveSettings();
                      }
                    : null,
                color: hasPlaylist ? Colors.white70 : Colors.white24,
              ),
              Expanded(
                child: SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    activeTrackColor: _purple,
                    inactiveTrackColor: Colors.white.withValues(alpha: 0.12),
                    thumbColor: _purple,
                    overlayColor: _purple.withValues(alpha: 0.2),
                    thumbShape:
                        const RoundSliderThumbShape(enabledThumbRadius: 5),
                    trackHeight: 2.5,
                  ),
                  child: Slider(
                    value: _muted ? 0 : _volume,
                    onChanged: hasPlaylist
                        ? (v) {
                            setState(() {
                              _volume = v;
                              _muted = false;
                            });
                            _player.setVolume(v);
                            _saveSettings();
                          }
                        : null,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _dropZone(
        Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xFF07080F),
                Color(0xFF0F1120),
                Color(0xFF1A1C2E),
              ],
            ),
          ),
          child: SafeArea(
            child: Row(
              children: [
                _sidebar(),
                Expanded(
                  child: Stack(
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: _playerArea(),
                      ),
                      if (_draggingFiles)
                        Positioned.fill(
                          child: IgnorePointer(
                            child: Container(
                              margin: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.7),
                                borderRadius: BorderRadius.circular(24),
                                border: Border.all(
                                  color: _cyan.withValues(alpha: 0.5),
                                  width: 2,
                                ),
                              ),
                              child: Center(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const LiquidGlassContainer(
                                      padding: EdgeInsets.all(24),
                                      borderRadius: 24,
                                      blur: 40,
                                      child: Icon(
                                        Icons.file_download_outlined,
                                        size: 64,
                                        color: _cyan,
                                      ),
                                    ),
                                    const SizedBox(height: 16),
                                    Text(
                                      'Drop Music Here',
                                      style: context.displaySmall.copyWith(
                                        color: Colors.white,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      'Audio files will be added to your library',
                                      style: context.bodyMedium,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ----------------------------- Settings Dialog -----------------------------

class SettingsDialog extends StatefulWidget {
  final bool showWaveform;
  final bool showVisualEffects;
  final double visualIntensity;
  final bool showLyrics;
  final bool autoPlay;
  final Function(
    bool,
    bool,
    double,
    bool,
    bool,
  ) onChanged;

  const SettingsDialog({
    super.key,
    required this.showWaveform,
    required this.showVisualEffects,
    required this.visualIntensity,
    required this.showLyrics,
    required this.autoPlay,
    required this.onChanged,
  });

  @override
  State<SettingsDialog> createState() => _SettingsDialogState();
}

class _SettingsDialogState extends State<SettingsDialog> {
  late bool _showWaveform;
  late bool _showVisualEffects;
  late double _visualIntensity;
  late bool _showLyrics;
  late bool _autoPlay;

  @override
  void initState() {
    super.initState();
    _showWaveform = widget.showWaveform;
    _showVisualEffects = widget.showVisualEffects;
    _visualIntensity = widget.visualIntensity;
    _showLyrics = widget.showLyrics;
    _autoPlay = widget.autoPlay;
  }

  void _applyChanges() {
    widget.onChanged(
      _showWaveform,
      _showVisualEffects,
      _visualIntensity,
      _showLyrics,
      _autoPlay,
    );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(30),
      child: LiquidGlassContainer(
        padding: EdgeInsets.zero,
        borderRadius: 24,
        blur: 40,
        borderWidth: 2,
        backgroundColor: const Color(0xFF0F1120).withValues(alpha: 0.8),
        width: 520,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 20, 14, 14),
              child: Row(
                children: [
                  const LiquidGlassContainer(
                    padding: EdgeInsets.all(8),
                    borderRadius: 10,
                    blur: 20,
                    child: Icon(
                      Icons.tune_rounded,
                      color: Color(0xFF7B71FF),
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      'Settings',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  LiquidGlassIconButton(
                    icon: Icons.close_rounded,
                    size: 34,
                    iconSize: 18,
                    onPressed: () => Navigator.pop(context),
                    color: Colors.white54,
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: Color(0x1AFFFFFF)),
            Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'PLAYBACK',
                    style: context.labelSmall.copyWith(
                      color: const Color(0xFF7B71FF),
                      letterSpacing: 1.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 12),
                  SwitchListTile(
                    title: Text(
                      'Auto-play on startup',
                      style: context.bodyLarge,
                    ),
                    subtitle: Text(
                      'Automatically play first track when app opens',
                      style: context.bodySmall,
                    ),
                    value: _autoPlay,
                    onChanged: (value) => setState(() => _autoPlay = value),
                    activeThumbColor: const Color(0xFF7B71FF),
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'APPEARANCE',
                    style: context.labelSmall.copyWith(
                      color: const Color(0xFF7B71FF),
                      letterSpacing: 1.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 12),
                  SwitchListTile(
                    title: Text(
                      'Waveform visualization',
                      style: context.bodyLarge,
                    ),
                    subtitle: Text(
                      'Show animated waveform during playback',
                      style: context.bodySmall,
                    ),
                    value: _showWaveform,
                    onChanged: (value) => setState(() => _showWaveform = value),
                    activeThumbColor: const Color(0xFF7B71FF),
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                  ),
                  SwitchListTile(
                    title: Text(
                      'Visual effects',
                      style: context.bodyLarge,
                    ),
                    subtitle: Text(
                      'Glow effects and animations',
                      style: context.bodySmall,
                    ),
                    value: _showVisualEffects,
                    onChanged: (value) =>
                        setState(() => _showVisualEffects = value),
                    activeThumbColor: const Color(0xFF7B71FF),
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                  ),
                  if (_showVisualEffects) ...[
                    Padding(
                      padding:
                          const EdgeInsets.only(left: 16, right: 16, top: 4),
                      child: Row(
                        children: [
                          Text(
                            'Intensity:',
                            style: context.bodyMedium,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Slider(
                              value: _visualIntensity,
                              min: 0.2,
                              max: 2.0,
                              divisions: 9,
                              label: _visualIntensity.toStringAsFixed(1),
                              onChanged: (value) =>
                                  setState(() => _visualIntensity = value),
                              activeColor: const Color(0xFF7B71FF),
                            ),
                          ),
                          Text(
                            _visualIntensity.toStringAsFixed(1),
                            style: context.labelMedium,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 4),
                  ],
                  SwitchListTile(
                    title: Text(
                      'Show lyrics',
                      style: context.bodyLarge,
                    ),
                    subtitle: Text(
                      'Display lyrics with auto-scroll and highlight',
                      style: context.bodySmall,
                    ),
                    value: _showLyrics,
                    onChanged: (value) => setState(() => _showLyrics = value),
                    activeThumbColor: const Color(0xFF7B71FF),
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: Text(
                          'Cancel',
                          style: context.bodyMedium,
                        ),
                      ),
                      const SizedBox(width: 10),
                      FilledButton.icon(
                        onPressed: _applyChanges,
                        icon: const Icon(Icons.save_rounded, size: 18),
                        label: Text(
                          'Apply Settings',
                          style: context.labelLarge,
                        ),
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFF7B71FF),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 12,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ----------------------------- AudioTrack Model -----------------------------

class AudioTrack {
  final String path;
  final String name;
  final int size;
  final DateTime dateAdded;

  String title = '';
  String artist = '';
  String album = '';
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

  AudioTrack({
    required this.path,
    required this.name,
    required this.size,
    required this.dateAdded,
  });
}

// ----------------------------- Metadata Editor Dialog -----------------------------

class MetadataEditorDialog extends StatefulWidget {
  final AudioTrack track;
  final Future<(Duration, bool)?> Function()? onBeforeWrite;
  final Future<void> Function((Duration, bool)? snapshot)? onAfterWrite;

  const MetadataEditorDialog({
    super.key,
    required this.track,
    this.onBeforeWrite,
    this.onAfterWrite,
  });

  @override
  State<MetadataEditorDialog> createState() => _MetadataEditorDialogState();
}

class _MetadataEditorDialogState extends State<MetadataEditorDialog> {
  late final TextEditingController title;
  late final TextEditingController artist;
  late final TextEditingController album;
  late final TextEditingController albumArtist;
  late final TextEditingController genre;
  late final TextEditingController composer;
  late final TextEditingController language;
  late final TextEditingController country;
  late final TextEditingController quality;
  late final TextEditingController year;
  late final TextEditingController trackNumber;
  late final TextEditingController comment;
  late final TextEditingController lyrics;

  Uint8List? _cover;
  String _coverMime = 'image/jpeg';
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final t = widget.track;
    title = TextEditingController(text: t.title);
    artist = TextEditingController(text: t.artist);
    album = TextEditingController(text: t.album);
    albumArtist = TextEditingController(text: t.albumArtist);
    genre = TextEditingController(text: t.genre);
    composer = TextEditingController(text: t.composer);
    language = TextEditingController(text: t.language);
    country = TextEditingController(text: t.country);
    quality = TextEditingController(text: t.quality);
    year = TextEditingController(text: t.year == 0 ? '' : '${t.year}');
    trackNumber = TextEditingController(text: t.track == 0 ? '' : '${t.track}');
    comment = TextEditingController(text: t.comment);
    lyrics = TextEditingController(text: t.lyrics);
    _cover = t.albumArt;
    _coverMime = t.coverMime.isEmpty ? 'image/jpeg' : t.coverMime;
  }

  @override
  void dispose() {
    for (final c in [
      title,
      artist,
      album,
      albumArtist,
      genre,
      composer,
      language,
      country,
      quality,
      year,
      trackNumber,
      comment,
      lyrics,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickCover() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.image,
      allowMultiple: false,
    );
    if (result == null || result.files.single.path == null) return;

    final path = result.files.single.path!;
    final bytes = await File(path).readAsBytes();
    final lower = path.toLowerCase();

    setState(() {
      _cover = bytes;
      _coverMime = lower.endsWith('.png') ? 'image/png' : 'image/jpeg';
    });
  }

  Future<void> _showErrorDialog(String message) async {
    return showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF11131F),
        title: const Row(
          children: [
            Icon(Icons.error_outline, color: Colors.red, size: 28),
            SizedBox(width: 12),
            Text('Cannot Save Metadata'),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'The file could not be modified. This is usually because:',
                style: TextStyle(fontSize: 14, color: Colors.white70),
              ),
              const SizedBox(height: 12),
              const Text(
                '• The file is marked as "Read-only"\n'
                '• Another program is using the file\n'
                '• You don\'t have permission to modify this file\n'
                '• The file is on a network drive or cloud storage',
                style: TextStyle(fontSize: 13, color: Colors.white54),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.orange.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                  border:
                      Border.all(color: Colors.orange.withValues(alpha: 0.3)),
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Try these solutions:',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Colors.orange,
                        fontSize: 13,
                      ),
                    ),
                    SizedBox(height: 8),
                    Text(
                      '1. Right-click the file → Properties → Uncheck "Read-only"\n'
                      '2. Close any media player using this file\n'
                      '3. Run the app as Administrator\n'
                      '4. Copy the file to your local drive',
                      style: TextStyle(fontSize: 12, color: Colors.white70),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'File: ${widget.track.name}',
                style: const TextStyle(
                  fontSize: 11,
                  color: Colors.white38,
                  fontFamily: 'monospace',
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Error: $message',
                style: TextStyle(
                  fontSize: 11,
                  color: Colors.red.shade300,
                  fontFamily: 'monospace',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
          FilledButton.icon(
            onPressed: () {
              Navigator.pop(context);
              if (Platform.isWindows) {
                try {
                  Process.run('explorer', ['/select,', widget.track.path]);
                } catch (_) {}
              }
            },
            icon: const Icon(Icons.folder_open, size: 16),
            label: const Text('Open File Location'),
          ),
        ],
      ),
    );
  }

  Future<void> _save() async {
    setState(() => _saving = true);

    TagLibFile? file;
    (Duration, bool)? playbackSnapshot;

    try {
      if (!TagLibFile.isSupported) {
        throw UnsupportedError('TagLib is not supported on this platform.');
      }

      if (widget.onBeforeWrite != null) {
        playbackSnapshot = await widget.onBeforeWrite!();
        await Future.delayed(const Duration(milliseconds: 500));
      }

      int retries = 5;
      Exception? lastError;
      int delayMs = 300;

      for (int attempt = 1; attempt <= retries; attempt++) {
        try {
          file = TagLibFile.open(widget.track.path);
          if (file != null) {
            final testComment = 'temp_${DateTime.now().millisecondsSinceEpoch}';
            file.comment = testComment;
            break;
          }
        } catch (e) {
          lastError = e is Exception ? e : Exception(e.toString());
          if (attempt < retries) {
            await Future.delayed(Duration(milliseconds: delayMs * attempt));
          }
        }
      }

      if (file == null) {
        await _showErrorDialog(lastError?.toString() ?? 'Unknown error');
        if (mounted) setState(() => _saving = false);
        return;
      }

      file.title = title.text.trim();
      file.artist = artist.text.trim();
      file.album = album.text.trim();
      file.genre = genre.text.trim();
      file.year = int.tryParse(year.text.trim()) ?? 0;
      file.track = int.tryParse(trackNumber.text.trim()) ?? 0;
      file.comment = comment.text.trim();

      final properties = <String, List<String>>{
        TagProperties.albumArtist: _values(albumArtist.text),
        TagProperties.composer: _values(composer.text),
        TagProperties.lyrics: _values(lyrics.text),
        'LANGUAGE': _values(language.text),
        'COUNTRY': _values(country.text),
        'QUALITY': _values(quality.text),
      };

      file.setProperties(properties);
      file.setCover(data: _cover, mimeType: _coverMime);

      final success = file.save();
      file.close();
      file = null;

      if (!success) {
        throw StateError('TagLib failed to save metadata');
      }

      widget.track.title = title.text.trim();
      widget.track.artist = artist.text.trim();
      widget.track.album = album.text.trim();
      widget.track.albumArtist = albumArtist.text.trim();
      widget.track.genre = genre.text.trim();
      widget.track.composer = composer.text.trim();
      widget.track.language = language.text.trim();
      widget.track.country = country.text.trim();
      widget.track.quality = quality.text.trim();
      widget.track.lyrics = lyrics.text;
      widget.track.comment = comment.text.trim();
      widget.track.year = int.tryParse(year.text.trim()) ?? 0;
      widget.track.track = int.tryParse(trackNumber.text.trim()) ?? 0;
      widget.track.albumArt = _cover;
      widget.track.coverMime = _coverMime;

      if (widget.onAfterWrite != null) {
        await widget.onAfterWrite!(playbackSnapshot);
      }

      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      file?.close();
      if (widget.onAfterWrite != null) {
        await widget.onAfterWrite!(playbackSnapshot);
      }
      if (!mounted) return;
      setState(() => _saving = false);

      await _showErrorDialog(e.toString());
    }
  }

  List<String> _values(String value) {
    final text = value.trim();
    return text.isEmpty ? <String>[] : <String>[text];
  }

  Widget _field(
    String label,
    TextEditingController controller, {
    IconData? icon,
    int maxLines = 1,
    TextInputType? keyboardType,
  }) {
    return TextField(
      controller: controller,
      maxLines: maxLines,
      keyboardType: keyboardType,
      style: context.bodyMedium,
      decoration: InputDecoration(
        labelText: label,
        labelStyle: context.bodySmall,
        prefixIcon: maxLines == 1 && icon != null
            ? Icon(icon, size: 18, color: Colors.white54)
            : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(30),
      child: LiquidGlassContainer(
        padding: EdgeInsets.zero,
        borderRadius: 24,
        blur: 40,
        borderWidth: 2,
        backgroundColor: const Color(0xFF0F1120).withValues(alpha: 0.9),
        width: 940,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 20, 14, 14),
              child: Row(
                children: [
                  const LiquidGlassContainer(
                    padding: EdgeInsets.all(8),
                    borderRadius: 10,
                    blur: 20,
                    child: Icon(
                      Icons.edit_note_rounded,
                      color: Color(0xFF7B71FF),
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      'Edit Song Metadata',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  LiquidGlassIconButton(
                    icon: Icons.close_rounded,
                    size: 34,
                    iconSize: 18,
                    onPressed: _saving ? null : () => Navigator.pop(context),
                    color: Colors.white54,
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: Color(0x1AFFFFFF)),
            Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Column(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(16),
                            child: _cover != null
                                ? Image.memory(
                                    _cover!,
                                    width: 140,
                                    height: 140,
                                    fit: BoxFit.cover,
                                  )
                                : Container(
                                    width: 140,
                                    height: 140,
                                    color: const Color(0xFF1A1C2E),
                                    child: const Icon(
                                      Icons.image_outlined,
                                      size: 48,
                                      color: Colors.white30,
                                    ),
                                  ),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              FilledButton.icon(
                                onPressed: _pickCover,
                                icon:
                                    const Icon(Icons.image_outlined, size: 16),
                                label: const Text('Change'),
                                style: FilledButton.styleFrom(
                                  backgroundColor: const Color(0xFF7B71FF),
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 8,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                ),
                              ),
                              if (_cover != null) ...[
                                const SizedBox(width: 6),
                                TextButton(
                                  onPressed: () =>
                                      setState(() => _cover = null),
                                  child: Text(
                                    'Remove',
                                    style: context.bodySmall.copyWith(
                                      color: Colors.red.shade300,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(width: 20),
                      Expanded(
                        child: Column(
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: _field('Title', title,
                                      icon: Icons.music_note),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: _field('Artist', artist,
                                      icon: Icons.person_outline),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: _field('Album', album,
                                      icon: Icons.album_outlined),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: _field('Album Artist', albumArtist,
                                      icon: Icons.groups_outlined),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: _field('Genre', genre,
                                      icon: Icons.category_outlined),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: _field('Composer', composer,
                                      icon: Icons.edit_note_outlined),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: _field('Year', year,
                                      icon: Icons.calendar_today_outlined,
                                      keyboardType: TextInputType.number),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: _field('Track #', trackNumber,
                                      icon: Icons.numbers_rounded,
                                      keyboardType: TextInputType.number),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child:
                            _field('Language', language, icon: Icons.language),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _field('Country', country, icon: Icons.public),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _field('Quality', quality,
                            icon: Icons.high_quality_outlined),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _field('Comment', comment, icon: Icons.comment_outlined),
                  const SizedBox(height: 12),
                  _field(
                    'Lyrics',
                    lyrics,
                    maxLines: 8,
                    keyboardType: TextInputType.multiline,
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Text(
                        'File: ${widget.track.name}',
                        style: context.labelSmall,
                      ),
                      const Spacer(),
                      Text(
                        '${widget.track.format.isEmpty ? 'Unknown' : widget.track.format} • '
                        '${widget.track.bitrate} kbps • '
                        '${widget.track.sampleRate} Hz • '
                        '${widget.track.channels} ch',
                        style: context.labelSmall.copyWith(
                          color: Colors.white30,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                        onPressed:
                            _saving ? null : () => Navigator.pop(context),
                        child: Text(
                          'Cancel',
                          style: context.bodyMedium,
                        ),
                      ),
                      const SizedBox(width: 10),
                      FilledButton.icon(
                        onPressed: _saving ? null : _save,
                        icon: _saving
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.save_rounded, size: 18),
                        label: Text(
                          _saving ? 'Saving...' : 'Save Changes',
                          style: context.labelLarge,
                        ),
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFF7B71FF),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 12,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
