import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:audioplayers/audioplayers.dart';
import 'package:desktop_drop/desktop_drop.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app/app_info.dart';
import '../app/shortcuts.dart';
import '../app/theme.dart';
import '../models/app_settings.dart';
import '../models/audio_track.dart';
import '../models/lyrics.dart';
import '../services/lyrics_service.dart';
import '../services/metadata_service.dart';
import '../services/update_service.dart';
import '../widgets/glass.dart';
import '../widgets/lyrics_panel.dart';
import '../widgets/metadata_dialog.dart';
import '../widgets/settings_dialog.dart';
import '../widgets/toast.dart';
import '../widgets/waveform.dart';

class _PendingPlayback {
  const _PendingPlayback(this.position, this.playing);

  final Duration position;
  final bool playing;
}

class HomePage extends StatefulWidget {
  const HomePage({super.key, this.launchArgs = const []});

  final List<String> launchArgs;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  static const MethodChannel _launchChannel = MethodChannel(
    'aurora_sounds/launch',
  );

  final AudioPlayer _player = AudioPlayer();
  final List<AudioTrack> _playlist = [];
  List<AudioTrack> _visible = [];

  final Completer<void> _libraryReady = Completer<void>();
  Future<void> _launchQueue = Future<void>.value();

  AudioTrack? _current;
  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;
  bool _playing = false;
  bool _loading = false;
  bool _draggingFiles = false;
  bool _switchingTrack = false;

  AppSettings _settings = const AppSettings();
  Lyrics _lyrics = Lyrics.empty;

  final ValueNotifier<Duration> _positionNotifier =
      ValueNotifier<Duration>(Duration.zero);
  final ValueNotifier<int> _lyricIndexNotifier = ValueNotifier<int>(-1);

  String _query = '';

  bool _checkingUpdate = false;
  bool _updateAvailable = false;
  Map<String, dynamic>? _updateInfo;

  _PendingPlayback? _pendingPlayback;

  StreamSubscription<Duration>? _positionSub;
  StreamSubscription<Duration>? _durationSub;
  StreamSubscription<void>? _completeSub;

  final ScrollController _listScroll = ScrollController();
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocus = FocusNode();
  final GlobalKey _searchFieldKey = GlobalKey();

  @override
  void initState() {
    super.initState();

    _player.setReleaseMode(ReleaseMode.stop);
    // The default frame-based updater rebuilds at display rate. Polling at a
    // fixed interval is much lighter while still keeping lyrics responsive.
    _player.positionUpdater = TimerPositionUpdater(
      getPosition: _player.getCurrentPosition,
      interval: const Duration(milliseconds: 80),
    );

    _positionSub = _player.onPositionChanged.listen((position) {
      if (!mounted) return;
      _position = position;
      _positionNotifier.value = position;
      final lineIndex = _lyrics.indexAt(position);
      if (lineIndex != _lyricIndexNotifier.value) {
        _lyricIndexNotifier.value = lineIndex;
      }
    });
    _durationSub = _player.onDurationChanged.listen((duration) {
      if (mounted && duration > Duration.zero && duration != _duration) {
        setState(() => _duration = duration);
      }
    });
    _completeSub = _player.onPlayerComplete.listen((_) => _onTrackComplete());

    HardwareKeyboard.instance.addHandler(_handleKeyEvent);
    _launchChannel.setMethodCallHandler(_handleLaunchCall);
    WidgetsBinding.instance.addPostFrameCallback((_) => _bootstrap());
  }

  @override
  void dispose() {
    _launchChannel.setMethodCallHandler(null);
    HardwareKeyboard.instance.removeHandler(_handleKeyEvent);
    _positionSub?.cancel();
    _durationSub?.cancel();
    _completeSub?.cancel();
    _player.dispose();
    _positionNotifier.dispose();
    _lyricIndexNotifier.dispose();
    _listScroll.dispose();
    _searchController.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  Future<void> _bootstrap() async {
    final launchPaths = _parseLaunchPaths(widget.launchArgs);
    try {
      await _loadSettings();
      await _loadPlaylist(autoPlay: launchPaths.isEmpty);
      if (launchPaths.isNotEmpty) {
        final played = await _playLaunchPaths(launchPaths);
        if (!played &&
            _settings.autoPlay &&
            _current == null &&
            _playlist.isNotEmpty) {
          await _playTrack(
            _visible.isNotEmpty ? _visible.first : _playlist.first,
          );
        }
      }
    } finally {
      if (!_libraryReady.isCompleted) _libraryReady.complete();
    }
    await _maybeShowWelcome();
    await Future<void>.delayed(const Duration(seconds: 3));
    if (mounted) unawaited(_checkForUpdates());
  }

  Future<void> _handleLaunchCall(MethodCall call) async {
    if (call.method != 'openFiles') return;
    final rawArgs = call.arguments;
    if (rawArgs is! List) return;
    final args = rawArgs.map((item) => item.toString()).toList();
    final paths = _parseLaunchPaths(args);
    if (paths.isEmpty) return;

    _launchQueue = _launchQueue.then((_) async {
      await _libraryReady.future;
      if (!mounted) return;
      await _playLaunchPaths(paths);
    });
    await _launchQueue;
  }

  List<String> _parseLaunchPaths(List<String> args) {
    final paths = <String>[];
    for (final raw in args) {
      var value = raw.trim();
      if (value.isEmpty || value.startsWith('--')) continue;
      if (value.length >= 2 &&
          ((value.startsWith('"') && value.endsWith('"')) ||
              (value.startsWith("'") && value.endsWith("'")))) {
        value = value.substring(1, value.length - 1).trim();
      }
      if (value.startsWith('file:')) {
        try {
          value = Uri.parse(value).toFilePath();
        } catch (_) {
          continue;
        }
      }
      final native = MetadataService.nativePath(value);
      if (native.isEmpty) continue;
      if (File(native).existsSync() || Directory(native).existsSync()) {
        if (!paths.any((p) => p.toLowerCase() == native.toLowerCase())) {
          paths.add(native);
        }
      }
    }
    return paths;
  }

  Future<bool> _playLaunchPaths(List<String> rawPaths) async {
    try {
      final files = await _collectAudioFiles(rawPaths);
      if (files.isEmpty) return false;

      if (mounted) setState(() => _loading = true);
      final newTracks = <AudioTrack>[];
      for (final path in files) {
        final lower = path.toLowerCase();
        if (_playlist.any((track) => track.path.toLowerCase() == lower)) {
          continue;
        }
        final file = File(path);
        if (!await file.exists()) continue;
        final stat = await file.stat();
        newTracks.add(
          AudioTrack(
            path: path,
            name: path.split(Platform.pathSeparator).last,
            size: stat.size,
            dateAdded: DateTime.now(),
          ),
        );
      }

      await MetadataService.readBatch(newTracks);
      if (!mounted) return false;

      if (newTracks.isNotEmpty) {
        setState(() {
          _playlist.addAll(newTracks);
          _loading = false;
        });
        _applyFilterAndSort();
        await _savePlaylist();
      } else {
        setState(() => _loading = false);
      }

      final requested = <String>[];
      for (final raw in rawPaths) {
        final native = MetadataService.nativePath(File(raw).absolute.path);
        if (files.any((file) => file.toLowerCase() == native.toLowerCase())) {
          requested.add(native.toLowerCase());
        }
      }
      final targetLower = requested.isNotEmpty
          ? requested.first
          : files.first.toLowerCase();
      final target = _playlist.firstWhere(
        (track) => track.path.toLowerCase() == targetLower,
        orElse: () => _playlist.last,
      );
      await _playTrack(target);
      return true;
    } catch (_) {
      return false;
    } finally {
      if (mounted && _loading) setState(() => _loading = false);
    }
  }

  Future<List<String>> _collectAudioFiles(List<String> rawPaths) async {
    final files = <String>[];
    final seen = <String>{};
    for (final raw in rawPaths) {
      final native = MetadataService.nativePath(File(raw).absolute.path);
      final type = await FileSystemEntity.type(native);
      if (type == FileSystemEntityType.directory) {
        try {
          await for (final entity in Directory(native).list(
            recursive: true,
            followLinks: false,
          )) {
            if (entity is File && MetadataService.isAudioFile(entity.path)) {
              final lower = entity.path.toLowerCase();
              if (seen.add(lower)) files.add(entity.path);
            }
          }
        } catch (_) {}
      } else if (type == FileSystemEntityType.file &&
          MetadataService.isAudioFile(native)) {
        if (seen.add(native.toLowerCase())) files.add(native);
      }
    }
    return files;
  }

  Future<void> _loadSettings() async {
    final settings = await AppSettings.load();
    if (!mounted) return;
    setState(() => _settings = settings);
    await _player.setVolume(settings.muted ? 0 : settings.volume);
  }

  void _updateSettings(AppSettings next) {
    if (!mounted) return;
    setState(() => _settings = next);
    _player.setVolume(next.muted ? 0 : next.volume);
    unawaited(next.save());
  }

  Future<void> _maybeShowWelcome() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (prefs.getBool('aurora_first_install_guide') ?? false) return;
      await prefs.setBool('aurora_first_install_guide', true);
      if (!mounted) return;
      await Future<void>.delayed(const Duration(milliseconds: 400));
      if (!mounted) return;
      showToast(
        context,
        title: 'Welcome to Aurora Sounds',
        message: 'Drop audio files into the window or press Ctrl+O to add music.',
        seconds: 6,
      );
    } catch (_) {}
  }

  // Library

  Future<void> _savePlaylist() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(
        'aurora_playlist',
        _playlist.map((track) => track.path).toList(),
      );
    } catch (_) {}
  }

  Future<void> _loadPlaylist({bool autoPlay = true}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getStringList('aurora_playlist') ?? const [];
      if (saved.isEmpty) return;

      if (mounted) setState(() => _loading = true);

      final newTracks = <AudioTrack>[];
      for (final raw in saved) {
        final path = MetadataService.nativePath(raw);
        final lower = path.toLowerCase();
        final file = File(path);
        if (!await file.exists()) continue;
        if (_playlist.any((track) => track.path.toLowerCase() == lower)) {
          continue;
        }
        if (newTracks.any((track) => track.path.toLowerCase() == lower)) {
          continue;
        }

        final stat = await file.stat();
        newTracks.add(
          AudioTrack(
            path: path,
            name: path.split(Platform.pathSeparator).last,
            size: stat.size,
            dateAdded: DateTime.now(),
          ),
        );
      }

      await MetadataService.readBatch(newTracks);
      _playlist.addAll(newTracks);

      if (!mounted) return;
      _applyFilterAndSort();
      if (autoPlay &&
          _settings.autoPlay &&
          _current == null &&
          _playlist.isNotEmpty) {
        final first = _visible.isNotEmpty ? _visible.first : _playlist.first;
        await _playTrack(first);
      }
    } catch (_) {
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _pickAudioFiles() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        allowMultiple: true,
        type: FileType.audio,
        dialogTitle: 'Select music files',
      );
      if (result == null) return;
      final paths = result.files
          .where((file) => file.path != null)
          .map((file) => file.path!)
          .toList();
      await _addPaths(paths);
    } catch (error) {
      if (!mounted) return;
      showToast(
        context,
        title: 'Could not open files',
        message: '$error',
        kind: ToastKind.error,
      );
    }
  }

  Future<void> _handleDrop(DropDoneDetails details) async {
    final paths = details.files
        .map((file) => file.path)
        .where((path) => path.isNotEmpty)
        .toList();
    await _addPaths(paths);
  }

  Future<void> _addPaths(List<String> rawPaths) async {
    if (rawPaths.isEmpty) return;

    final files = await _collectAudioFiles(rawPaths);

    if (files.isEmpty) {
      if (mounted) {
        showToast(
          context,
          title: 'No supported audio files found',
          message: 'Supported: MP3, FLAC, M4A, OGG, Opus, WAV, AIFF, WMA.',
        );
      }
      return;
    }

    if (mounted) setState(() => _loading = true);

    try {
      final newTracks = <AudioTrack>[];
      for (final path in files) {
        final lower = path.toLowerCase();
        if (_playlist.any((track) => track.path.toLowerCase() == lower)) {
          continue;
        }
        if (newTracks.any((track) => track.path.toLowerCase() == lower)) {
          continue;
        }

        final file = File(path);
        if (!await file.exists()) continue;
        final stat = await file.stat();
        newTracks.add(
          AudioTrack(
            path: path,
            name: path.split(Platform.pathSeparator).last,
            size: stat.size,
            dateAdded: DateTime.now(),
          ),
        );
      }

      await MetadataService.readBatch(newTracks);
      _playlist.addAll(newTracks);
      final added = newTracks.length;

      if (!mounted) return;
      if (added == 0) {
        showToast(
          context,
          title: 'Already in your library',
          message: 'The selected tracks were not added again.',
        );
        return;
      }

      _applyFilterAndSort();
      await _savePlaylist();

      if (_settings.autoPlay && _current == null && _playlist.isNotEmpty) {
        await _playTrack(_visible.isNotEmpty ? _visible.first : _playlist.first);
      }

      if (mounted) {
        showToast(
          context,
          title: added == 1 ? 'Added 1 track' : 'Added $added tracks',
          kind: ToastKind.success,
        );
      }
    } catch (error) {
      if (mounted) {
        showToast(
          context,
          title: 'Import failed',
          message: '$error',
          kind: ToastKind.error,
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _applyFilterAndSort() {
    final query = _query.trim().toLowerCase();
    var list = _playlist.where((track) {
      if (query.isEmpty) return true;
      return [
        track.title,
        track.artist,
        track.album,
        track.genre,
        track.lyrics,
      ].any((value) => value.toLowerCase().contains(query));
    }).toList();

    int compare(AudioTrack a, AudioTrack b) {
      switch (_settings.sort) {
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
    if (!_settings.ascending) list = list.reversed.toList();

    if (!mounted) return;
    setState(() => _visible = list);
  }

  void _clearSearch() {
    _searchController.clear();
    setState(() => _query = '');
    _applyFilterAndSort();
  }

  Future<void> _removeTrack(AudioTrack track) async {
    final wasCurrent = identical(_current, track);
    if (wasCurrent) {
      try {
        await _player.stop();
        await _player.release();
      } catch (_) {}
    }
    if (!mounted) return;

    if (wasCurrent) {
      _resetPosition(Duration.zero);
      _lyricIndexNotifier.value = -1;
    }
    setState(() {
      _playlist.remove(track);
      if (wasCurrent) {
        _current = null;
        _playing = false;
        _duration = Duration.zero;
        _lyrics = Lyrics.empty;
      }
    });
    _applyFilterAndSort();
    await _savePlaylist();
  }

  void _resetPosition(Duration value) {
    _position = value;
    _positionNotifier.value = value;
  }

  Future<void> _clearPlaylist() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: const Color(0xFF191C2E),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: Color(0x1FFFFFFF)),
        ),
        title: const Text(
          'Clear library?',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
        ),
        content: Text(
          'This removes ${_playlist.length} tracks from Aurora Sounds. '
          'The audio files on disk are not deleted.',
          style: const TextStyle(
            fontSize: 13,
            height: 1.5,
            color: AuroraColors.textMuted,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFD9534F),
              foregroundColor: Colors.white,
            ),
            child: const Text('Clear library'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      await _player.stop();
      await _player.release();
    } catch (_) {}
    if (!mounted) return;
    _resetPosition(Duration.zero);
    _lyricIndexNotifier.value = -1;
    setState(() {
      _playlist.clear();
      _visible = [];
      _current = null;
      _playing = false;
      _duration = Duration.zero;
      _lyrics = Lyrics.empty;
    });
    await _savePlaylist();
  }

  // Playback

  Future<void> _playTrack(AudioTrack track) async {
    if (!await File(track.path).exists()) {
      if (!mounted) return;
      showToast(
        context,
        title: 'File not found',
        message: track.path,
        kind: ToastKind.error,
      );
      return;
    }
    if (!mounted) return;

    _switchingTrack = true;
    try {
      if (!track.detailsLoaded) {
        await MetadataService.read(track);
      }
      if (!mounted) return;

      _resetPosition(Duration.zero);
      _lyricIndexNotifier.value = -1;
      setState(() {
        _current = track;
        _loading = true;
        _playing = false;
        _duration = track.duration;
        _lyrics = Lyrics.empty;
      });

      await _loadLyrics(track);

      await _player.stop();
      await _player.release();
      await _player.play(DeviceFileSource(track.path));
      await _player.setVolume(_settings.muted ? 0 : _settings.volume);
      if (!mounted) return;
      setState(() {
        _loading = false;
        _playing = true;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _playing = false;
      });
      showToast(
        context,
        title: 'Playback failed',
        message: '$error',
        kind: ToastKind.error,
      );
    } finally {
      _switchingTrack = false;
    }
  }

  Future<void> _togglePlay() async {
    if (_loading) return;
    if (_current == null) {
      if (_playlist.isEmpty) {
        await _pickAudioFiles();
      } else {
        await _playTrack(_visible.isNotEmpty ? _visible.first : _playlist.first);
      }
      return;
    }

    if (_playing) {
      await _player.pause();
      if (mounted) setState(() => _playing = false);
    } else {
      if (_duration > Duration.zero && _position >= _duration) {
        await _playTrack(_current!);
        return;
      }
      try {
        await _player.resume();
        if (mounted) setState(() => _playing = true);
      } catch (_) {
        await _playTrack(_current!);
      }
    }
  }

  void _onTrackComplete() {
    if (!mounted || _switchingTrack) return;
    if (_settings.repeatMode == 2 && _current != null) {
      _playTrack(_current!);
      return;
    }
    _playNext(auto: true);
  }

  void _playNext({bool auto = false}) {
    if (_visible.isEmpty) {
      if (_playlist.isNotEmpty) _playTrack(_playlist.first);
      return;
    }
    if (_current == null) {
      _playTrack(_visible.first);
      return;
    }

    final index = _visible.indexOf(_current!);
    final currentIndex = index < 0 ? 0 : index;
    int target;

    if (_settings.shuffle && _visible.length > 1) {
      final random = Random();
      do {
        target = random.nextInt(_visible.length);
      } while (target == currentIndex);
    } else {
      target = currentIndex + 1;
      if (target >= _visible.length) {
        if (!auto || _settings.repeatMode == 1) {
          target = 0;
        } else {
          _player.stop();
          _resetPosition(_duration);
          _lyricIndexNotifier.value = _lyrics.indexAt(_duration);
          if (mounted) setState(() => _playing = false);
          return;
        }
      }
    }
    _playTrack(_visible[target]);
  }

  void _previous() {
    if (_current == null) return;
    if (_position > const Duration(seconds: 3)) {
      _seek(Duration.zero);
      return;
    }
    if (_visible.isEmpty) return;

    final index = _visible.indexOf(_current!);
    final currentIndex = index < 0 ? 0 : index;
    int target;

    if (_settings.shuffle && _visible.length > 1) {
      final random = Random();
      do {
        target = random.nextInt(_visible.length);
      } while (target == currentIndex);
    } else {
      target = (currentIndex - 1 + _visible.length) % _visible.length;
    }
    _playTrack(_visible[target]);
  }

  Future<void> _seek(Duration position) async {
    if (_current == null) return;
    var target = position;
    if (target < Duration.zero) target = Duration.zero;
    if (_duration > Duration.zero && target > _duration) target = _duration;

    try {
      await _player.seek(target);
    } catch (_) {}
    if (!mounted) return;
    _resetPosition(target);
    _lyricIndexNotifier.value = _lyrics.indexAt(target);
  }

  void _toggleMute() {
    _updateSettings(_settings.copyWith(muted: !_settings.muted));
  }

  void _changeVolume(double value) {
    final volume = value.clamp(0.0, 1.0);
    _updateSettings(_settings.copyWith(volume: volume, muted: false));
  }

  void _toggleShuffle() {
    if (_playlist.isEmpty) return;
    _updateSettings(_settings.copyWith(shuffle: !_settings.shuffle));
  }

  void _cycleRepeat() {
    if (_playlist.isEmpty) return;
    final next = (_settings.repeatMode + 1) % 3;
    _updateSettings(_settings.copyWith(repeatMode: next));
  }

  void _toggleSidebar() {
    _updateSettings(_settings.copyWith(sidebarOpen: !_settings.sidebarOpen));
  }

  void _toggleLyrics() {
    _updateSettings(_settings.copyWith(showLyrics: !_settings.showLyrics));
  }

  void _focusSearch() {
    if (!_settings.sidebarOpen) {
      _updateSettings(_settings.copyWith(sidebarOpen: true));
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _searchFocus.requestFocus();
    });
  }

  // Lyrics

  Future<void> _loadLyrics(AudioTrack track) async {
    final lyrics = await LyricsService.load(track);
    if (!mounted || !identical(_current, track)) return;
    setState(() => _lyrics = lyrics);
    _lyricIndexNotifier.value = lyrics.indexAt(_position);
  }

  // Metadata editing

  Future<void> _editTrack(AudioTrack track) async {
    if (!track.detailsLoaded) {
      await MetadataService.read(track);
      if (!mounted) return;
      setState(() {});
    }

    final result = await showDialog<MetadataSaveResult>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.72),
      builder: (_) => MetadataEditorDialog(
        track: track,
        onBeforeWrite: () => _suspendPlaybackForEdit(track),
        onAfterWrite: () => _resumePlaybackAfterEdit(track),
      ),
    );
    if (result == null) return;

    await MetadataService.read(track);
    if (!mounted) return;
    _applyFilterAndSort();
    await _savePlaylist();

    if (identical(_current, track)) {
      await _loadLyrics(track);
    }
    if (!mounted) return;

    if (result.warnings.isEmpty) {
      showToast(
        context,
        title: 'Metadata saved',
        message: 'Updated "${track.title}".',
        kind: ToastKind.success,
      );
    } else {
      showToast(
        context,
        title: 'Metadata saved',
        message: result.warnings.join(' '),
        seconds: 5,
      );
    }
  }

  Future<void> _suspendPlaybackForEdit(AudioTrack track) async {
    if (!identical(_current, track)) return;
    _pendingPlayback = _PendingPlayback(_position, _playing);
    try {
      // stop() keeps the media source attached on Windows, which leaves the
      // audio file locked. release() frees it before TagLib writes to disk.
      await _player.stop();
      await _player.release();
    } catch (_) {}
    await Future<void>.delayed(const Duration(milliseconds: 220));
  }

  Future<void> _resumePlaybackAfterEdit(AudioTrack track) async {
    final pending = _pendingPlayback;
    _pendingPlayback = null;
    if (pending == null || !identical(_current, track)) return;

    try {
      await _player.play(DeviceFileSource(track.path));
      await _player.setVolume(_settings.muted ? 0 : _settings.volume);
      await _player.seek(pending.position);
      if (!pending.playing) await _player.pause();
      if (mounted) {
        _resetPosition(pending.position);
        _lyricIndexNotifier.value = _lyrics.indexAt(pending.position);
        setState(() => _playing = pending.playing);
      }
    } catch (_) {
      if (mounted) setState(() => _playing = false);
    }
  }

  // Settings and updates

  Future<void> _openSettings() async {
    final updated = await showDialog<AppSettings>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.72),
      builder: (_) => SettingsDialog(settings: _settings),
    );
    if (updated == null || !mounted) return;

    final lyricsWasHidden = !_settings.showLyrics;
    _updateSettings(updated);
    if (lyricsWasHidden && updated.showLyrics && _current != null) {
      await _loadLyrics(_current!);
    }
  }

  Future<void> _checkForUpdates({bool manual = false}) async {
    if (_checkingUpdate) return;
    if (mounted) setState(() => _checkingUpdate = true);

    try {
      final info = await UpdateChecker.checkForUpdate();
      if (!mounted) return;
      setState(() {
        _checkingUpdate = false;
        if (info != null) {
          _updateAvailable = true;
          _updateInfo = info;
        }
      });

      if (info != null) {
        showToast(
          context,
          title: 'Update available',
          message:
              'Aurora Sounds v${info['version']} is ready. Open the release page from the sidebar to install it.',
          seconds: 7,
        );
      } else if (manual) {
        showToast(
          context,
          title: 'You are up to date',
          message: 'Aurora Sounds v${AppInfo.version} is the latest version.',
          kind: ToastKind.success,
        );
      }
    } on UpdateCheckException catch (error) {
      if (!mounted) return;
      setState(() => _checkingUpdate = false);
      if (manual) {
        showToast(
          context,
          title: 'Update check failed',
          message: error.message,
          kind: ToastKind.error,
        );
      }
    }
  }

  Future<void> _onUpdateTap() async {
    if (_updateAvailable && _updateInfo != null) {
      final download = _updateInfo!['download_url'] as String?;
      final url = (download != null && download.isNotEmpty)
          ? download
          : (_updateInfo!['url'] as String? ?? AppInfo.releasesUrl);
      await _openUrl(url);
      return;
    }
    if (!_checkingUpdate) await _checkForUpdates(manual: true);
  }

  Future<void> _openUrl(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null) return;
    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    } catch (_) {}
  }

  // UI helpers

  String _formatDuration(Duration duration) {
    final minutes = duration.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = duration.inSeconds.remainder(60).toString().padLeft(2, '0');
    final hours = duration.inHours;
    return hours > 0 ? '$hours:$minutes:$seconds' : '$minutes:$seconds';
  }

  String _formatBytes(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    if (bytes < 1024 * 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB';
  }

  int _paletteIndex(AudioTrack? track) {
    if (track == null) return 0;
    var sum = 0;
    for (final unit in track.path.codeUnits) {
      sum = (sum + unit) % 9973;
    }
    return sum % AuroraColors.artPalette.length;
  }

  (Color, Color) _trackColors(AudioTrack? track) {
    final index = _paletteIndex(track);
    final first = AuroraColors.artPalette[index];
    final second = AuroraColors.artPalette[(index + 2) % AuroraColors.artPalette.length];
    return (first, second);
  }

  String get _repeatTooltip {
    return switch (_settings.repeatMode) {
      0 => 'Repeat off',
      1 => 'Repeat all',
      _ => 'Repeat one',
    };
  }

  bool get _isTyping {
    final focus = FocusManager.instance.primaryFocus;
    final context = focus?.context;
    if (context == null) return false;
    return context.widget is EditableText ||
        context.findAncestorStateOfType<EditableTextState>() != null;
  }

  void _handlePointerDown(PointerDownEvent event) {
    if (!_searchFocus.hasFocus) return;
    final box =
        _searchFieldKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return;
    final local = box.globalToLocal(event.position);
    if (!(Offset.zero & box.size).contains(local)) {
      _searchFocus.unfocus();
    }
  }

  bool _handleKeyEvent(KeyEvent event) {
    if (!mounted) return false;
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) return false;

    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.escape && _searchFocus.hasFocus) {
      _searchFocus.unfocus();
      return false;
    }

    final keyboard = HardwareKeyboard.instance;
    final route = ModalRoute.of(context);
    final action = resolvePlayerShortcut(
      key: key,
      isRepeat: event is KeyRepeatEvent,
      control: keyboard.isControlPressed,
      alt: keyboard.isAltPressed,
      meta: keyboard.isMetaPressed,
      typing: _isTyping,
      routeIsCurrent: route?.isCurrent ?? true,
    );
    if (action == null) return false;

    switch (action) {
      case PlayerShortcut.togglePlay:
        unawaited(_togglePlay());
      case PlayerShortcut.seekBackward:
        unawaited(_seek(_position - const Duration(seconds: 5)));
      case PlayerShortcut.seekForward:
        unawaited(_seek(_position + const Duration(seconds: 5)));
      case PlayerShortcut.previous:
        _previous();
      case PlayerShortcut.next:
        _playNext();
      case PlayerShortcut.volumeUp:
        _changeVolume(_settings.volume + 0.05);
      case PlayerShortcut.volumeDown:
        _changeVolume(_settings.volume - 0.05);
      case PlayerShortcut.toggleMute:
        _toggleMute();
      case PlayerShortcut.toggleShuffle:
        _toggleShuffle();
      case PlayerShortcut.cycleRepeat:
        _cycleRepeat();
      case PlayerShortcut.toggleLyrics:
        _toggleLyrics();
      case PlayerShortcut.editTrack:
        final current = _current;
        if (current != null) unawaited(_editTrack(current));
      case PlayerShortcut.addFiles:
        unawaited(_pickAudioFiles());
      case PlayerShortcut.focusSearch:
        _focusSearch();
    }
    return true;
  }

  // Layout

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: DropTarget(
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
        child: Listener(
          behavior: HitTestBehavior.translucent,
          onPointerDown: _handlePointerDown,
          child: Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFF06070D),
                  Color(0xFF0D0F1D),
                  Color(0xFF151830),
                ],
              ),
            ),
            child: Stack(
              children: [
                const _AuroraBackdrop(),
                SafeArea(
                  child: Row(
                    children: [
                      _buildSidebar(),
                      Expanded(
                        child: Stack(
                          children: [
                            Padding(
                              padding: const EdgeInsets.all(12),
                              child: _buildPlayerArea(),
                            ),
                            if (_draggingFiles)
                              Positioned.fill(
                                child: IgnorePointer(
                                  child: _buildDropOverlay(),
                                ),
                              ),
                          ],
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

  Widget _buildSidebar() {
    return ClipRect(
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
        width: _settings.sidebarOpen ? 340 : 0,
        decoration: BoxDecoration(
          color: const Color(0x66080A14),
          border: Border(
            right: BorderSide(
              color: _settings.sidebarOpen
                  ? Colors.white.withValues(alpha: 0.06)
                  : Colors.transparent,
            ),
          ),
        ),
        child: _settings.sidebarOpen
            ? SizedBox(
                width: 340,
                child: Column(
                  children: [
                    _buildSidebarHeader(),
                    _buildSearchField(),
                    _buildSortRow(),
                    _buildLibraryStats(),
                    const Divider(height: 1),
                    Expanded(child: _buildTrackList()),
                    _buildSidebarFooter(),
                  ],
                ),
              )
            : const SizedBox.shrink(),
      ),
    );
  }

  Widget _buildSidebarHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 14, 10, 10),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AuroraColors.purple, AuroraColors.cyan],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.music_note_rounded,
              color: Colors.white,
              size: 20,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Aurora Sounds',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.subtitle.copyWith(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text('Local library', style: context.caption.copyWith(fontSize: 10.5)),
              ],
            ),
          ),
          GlassIconButton(
            icon: Icons.add_rounded,
            size: 34,
            iconSize: 19,
            tooltip: 'Add music (Ctrl+O)',
            color: AuroraColors.purple,
            onPressed: _pickAudioFiles,
          ),
          const SizedBox(width: 5),
          GlassIconButton(
            icon: Icons.tune_rounded,
            size: 34,
            iconSize: 17,
            tooltip: 'Settings',
            onPressed: _openSettings,
          ),
          const SizedBox(width: 5),
          GlassIconButton(
            icon: Icons.delete_sweep_outlined,
            size: 34,
            iconSize: 17,
            tooltip: 'Clear library',
            color: _playlist.isEmpty ? Colors.white24 : const Color(0xFFFF8585),
            onPressed: _playlist.isEmpty ? null : _clearPlaylist,
          ),
        ],
      ),
    );
  }

  Widget _buildSearchField() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 0, 14, 8),
      child: TextField(
        key: _searchFieldKey,
        controller: _searchController,
        focusNode: _searchFocus,
        onChanged: (value) {
          _query = value;
          _applyFilterAndSort();
        },
        style: const TextStyle(fontSize: 13, color: Colors.white),
        decoration: InputDecoration(
          hintText: 'Search title, artist, album...',
          isDense: true,
          prefixIcon: const Padding(
            padding: EdgeInsets.only(left: 2),
            child: Icon(Icons.search_rounded, size: 18, color: Colors.white38),
          ),
          prefixIconConstraints: const BoxConstraints(minWidth: 34),
          suffixIcon: _query.isEmpty
              ? null
              : IconButton(
                  tooltip: 'Clear search',
                  icon: const Icon(
                    Icons.close_rounded,
                    size: 16,
                    color: Colors.white38,
                  ),
                  onPressed: _clearSearch,
                  splashRadius: 16,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                ),
        ),
      ),
    );
  }

  Widget _buildSortRow() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 0, 14, 8),
      child: Row(
        children: [
          Expanded(
            child: Container(
              height: 34,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.04),
                borderRadius: BorderRadius.circular(9),
                border: Border.all(color: const Color(0x0FFFFFFF)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.sort_rounded, size: 15, color: Colors.white38),
                  const SizedBox(width: 7),
                  Expanded(
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: _settings.sort,
                        isExpanded: true,
                        isDense: true,
                        dropdownColor: const Color(0xFF1B1E33),
                        borderRadius: BorderRadius.circular(10),
                        icon: const Icon(
                          Icons.expand_more_rounded,
                          size: 17,
                          color: Colors.white38,
                        ),
                        style: const TextStyle(fontSize: 12.5, color: Colors.white70),
                        items: const [
                          DropdownMenuItem(value: 'Title', child: Text('Title')),
                          DropdownMenuItem(value: 'Artist', child: Text('Artist')),
                          DropdownMenuItem(value: 'Album', child: Text('Album')),
                          DropdownMenuItem(value: 'Genre', child: Text('Genre')),
                          DropdownMenuItem(value: 'Date', child: Text('Date added')),
                          DropdownMenuItem(value: 'Size', child: Text('File size')),
                        ],
                        onChanged: (value) {
                          if (value == null) return;
                          _updateSettings(_settings.copyWith(sort: value));
                          _applyFilterAndSort();
                        },
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 6),
          GlassIconButton(
            icon: _settings.ascending
                ? Icons.arrow_upward_rounded
                : Icons.arrow_downward_rounded,
            size: 34,
            iconSize: 15,
            tooltip: _settings.ascending ? 'Ascending' : 'Descending',
            onPressed: () {
              _updateSettings(
                _settings.copyWith(ascending: !_settings.ascending),
              );
              _applyFilterAndSort();
            },
          ),
        ],
      ),
    );
  }

  Widget _buildLibraryStats() {
    if (_playlist.isEmpty) return const SizedBox.shrink();
    final totalSize = _playlist.fold<int>(0, (sum, track) => sum + track.size);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: Row(
        children: [
          Text(
            _query.isEmpty
                ? '${_playlist.length} ${_playlist.length == 1 ? 'track' : 'tracks'}'
                : '${_visible.length} of ${_playlist.length} tracks',
            style: context.caption.copyWith(fontSize: 10.5),
          ),
          const Spacer(),
          Text(
            _formatBytes(totalSize),
            style: context.caption.copyWith(fontSize: 10.5),
          ),
        ],
      ),
    );
  }

  Widget _buildTrackList() {
    if (_visible.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.04),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: const Color(0x0FFFFFFF)),
                ),
                child: const Icon(
                  Icons.library_music_outlined,
                  size: 30,
                  color: Colors.white24,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                _playlist.isEmpty ? 'Your library is empty' : 'No matches',
                style: context.subtitle.copyWith(color: Colors.white70, fontSize: 14),
              ),
              const SizedBox(height: 4),
              Text(
                _playlist.isEmpty
                    ? 'Add songs or drop a folder here'
                    : 'Try a different search term',
                textAlign: TextAlign.center,
                style: context.caption,
              ),
              if (_playlist.isEmpty) ...[
                const SizedBox(height: 14),
                FilledButton.icon(
                  onPressed: _pickAudioFiles,
                  icon: const Icon(Icons.add_rounded, size: 17),
                  label: const Text('Add music'),
                  style: FilledButton.styleFrom(
                    backgroundColor: AuroraColors.purple,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    textStyle: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      );
    }

    return Scrollbar(
      controller: _listScroll,
      thumbVisibility: true,
      child: ListView.builder(
        controller: _listScroll,
        padding: const EdgeInsets.fromLTRB(8, 6, 8, 6),
        itemCount: _visible.length,
        itemBuilder: (context, index) {
          final track = _visible[index];
          return _TrackTile(
            track: track,
            index: index,
            isCurrent: identical(track, _current),
            isPlaying: _playing && identical(track, _current),
            colors: _trackColors(track),
            durationLabel: _formatDuration(track.duration),
            onTap: () => _playTrack(track),
            onEdit: () => _editTrack(track),
            onRemove: () => _removeTrack(track),
          );
        },
      ),
    );
  }

  Widget _buildSidebarFooter() {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 8, 14, 10),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: Color(0x0FFFFFFF))),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.03),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0x0FFFFFFF)),
            ),
            child: Row(
              children: [
                Icon(
                  _updateAvailable
                      ? Icons.system_update_rounded
                      : Icons.verified_outlined,
                  size: 15,
                  color: _updateAvailable ? AuroraColors.purple : Colors.white38,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _checkingUpdate
                        ? 'Checking for updates...'
                        : _updateAvailable
                            ? 'Update available: v${_updateInfo?['version'] ?? ''}'
                            : 'Aurora Sounds v${AppInfo.version}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.caption.copyWith(
                      fontSize: 11,
                      color: _updateAvailable
                          ? Colors.white70
                          : Colors.white38,
                    ),
                  ),
                ),
                InkWell(
                  onTap: _onUpdateTap,
                  borderRadius: BorderRadius.circular(6),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 3,
                    ),
                    child: Text(
                      _checkingUpdate
                          ? '...'
                          : _updateAvailable
                              ? 'Download'
                              : 'Check',
                      style: context.caption.copyWith(
                        fontSize: 11,
                        color: AuroraColors.purple,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 7),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _FooterLink(label: 'GitHub', onTap: () => _openUrl(AppInfo.repoUrl)),
              _footerDot(),
              _FooterLink(
                label: 'Releases',
                onTap: () => _openUrl(AppInfo.releasesUrl),
              ),
              _footerDot(),
              Text(
                'Support',
                style: context.caption.copyWith(fontSize: 10.5, color: Colors.white38),
              ),
              const SizedBox(width: 6),
              _donationChip(
                'TRX',
                const Color(0xFFFF4D4D),
                'https://tronscan.org/#/address/TYJEV6ttaMqphxZH36CpMCoGn887RMB43r',
              ),
              const SizedBox(width: 4),
              _donationChip(
                'USDT',
                const Color(0xFF26A17B),
                'https://tronscan.org/#/address/TYJEV6ttaMqphxZH36CpMCoGn887RMB43r',
              ),
              const SizedBox(width: 4),
              _donationChip(
                'BTC',
                const Color(0xFFF7931A),
                'https://blockchair.com/bitcoin/address/bc1qny7h6t65mpk8qxrhgpen5p08czjhjxcqujcjkg',
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _footerDot() => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6),
        child: Text(
          '·',
          style: context.caption.copyWith(fontSize: 11, color: Colors.white24),
        ),
      );

  Widget _donationChip(String label, Color color, String url) {
    return Tooltip(
      message: 'Support Aurora Sounds with $label',
      child: InkWell(
        onTap: () => _openUrl(url),
        borderRadius: BorderRadius.circular(6),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.13),
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: color.withValues(alpha: 0.24)),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 9.5,
              fontWeight: FontWeight.w600,
              color: color.withValues(alpha: 0.9),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPlayerArea() {
    final track = _current;
    final (colorA, colorB) = _trackColors(track);

    return Column(
      children: [
        _buildTopBar(),
        Expanded(
          child: Center(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(24, 4, 24, 16),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 760),
                child: Column(
                  children: [
                    const SizedBox(height: 6),
                    _buildArtwork(track),
                    const SizedBox(height: 18),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Flexible(
                          child: Text(
                            track?.title ?? 'Nothing playing',
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: context.display.copyWith(fontSize: 24),
                          ),
                        ),
                        if (track != null) ...[
                          const SizedBox(width: 6),
                          GlassIconButton(
                            icon: Icons.edit_outlined,
                            size: 30,
                            iconSize: 15,
                            tooltip: 'Edit metadata (Ctrl+E)',
                            color: Colors.white54,
                            onPressed: () => _editTrack(track),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      track == null
                          ? 'Drop audio files here or add music to get started'
                          : '${track.artist}  ·  ${track.album}',
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.body.copyWith(
                        color: AuroraColors.textMuted,
                        fontSize: 13,
                      ),
                    ),
                    if (track != null) ...[
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        alignment: WrapAlignment.center,
                        children: [
                          if (track.genre.isNotEmpty) _chip(track.genre),
                          if (track.year > 0) _chip('${track.year}'),
                          if (track.format.isNotEmpty)
                            _chip(track.format.toUpperCase()),
                          if (track.bitrate > 0) _chip('${track.bitrate} kbps'),
                          if (track.sampleRate > 0)
                            _chip(
                              '${(track.sampleRate / 1000).toStringAsFixed(1)} kHz',
                            ),
                        ],
                      ),
                      if (_settings.showLyrics) ...[
                        const SizedBox(height: 16),
                        ValueListenableBuilder<int>(
                          valueListenable: _lyricIndexNotifier,
                          builder: (context, currentLyricIndex, _) {
                            return LyricsPanel(
                              lyrics: _lyrics,
                              currentIndex: currentLyricIndex,
                              fontSize: _settings.lyricsFontSize,
                              showTimestamps: _settings.lyricsShowTimestamps,
                              autoScroll: _settings.lyricsAutoScroll,
                              centered: _settings.lyricsCentered,
                              onSeek: _seek,
                              onEdit: () => _editTrack(track),
                              onAutoScrollChanged: (value) => _updateSettings(
                                _settings.copyWith(lyricsAutoScroll: value),
                              ),
                              onShowTimestampsChanged: (value) =>
                                  _updateSettings(
                                _settings.copyWith(lyricsShowTimestamps: value),
                              ),
                              onFontSizeChanged: (value) => _updateSettings(
                                _settings.copyWith(lyricsFontSize: value),
                              ),
                              onCenteredChanged: (value) => _updateSettings(
                                _settings.copyWith(lyricsCentered: value),
                              ),
                            );
                          },
                        ),
                      ],
                      const SizedBox(height: 14),
                      WaveformView(
                        enabled: _settings.showWaveform,
                        playing: _playing,
                        effectsEnabled: _settings.showVisualEffects,
                        intensity: _settings.visualIntensity,
                        colorA: colorA,
                        colorB: colorB,
                        placeholder: track.title,
                      ),
                      const SizedBox(height: 8),
                      _ProgressBar(
                        positionListenable: _positionNotifier,
                        duration: _duration,
                        onSeek: _seek,
                      ),
                      const SizedBox(height: 10),
                      _buildControls(track),
                    ] else ...[
                      const SizedBox(height: 22),
                      Wrap(
                        spacing: 10,
                        runSpacing: 8,
                        alignment: WrapAlignment.center,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          OutlinedButton.icon(
                            onPressed: _pickAudioFiles,
                            icon: const Icon(Icons.add_rounded, size: 17),
                            label: const Text('Add music'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.white,
                              side: const BorderSide(color: Color(0x33FFFFFF)),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 11,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                              textStyle: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          Text(
                            'or drag and drop files here',
                            style: context.caption.copyWith(fontSize: 11.5),
                          ),
                        ],
                      ),
                      const SizedBox(height: 26),
                      _buildControls(track),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTopBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 4, 4, 0),
      child: Row(
        children: [
          GlassIconButton(
            icon: _settings.sidebarOpen
                ? Icons.menu_open_rounded
                : Icons.menu_rounded,
            size: 38,
            iconSize: 20,
            tooltip: _settings.sidebarOpen ? 'Hide library' : 'Show library',
            onPressed: _toggleSidebar,
          ),
          const SizedBox(width: 12),
          Text(
            _settings.sidebarOpen ? 'Now Playing' : 'Aurora Sounds',
            style: context.subtitle.copyWith(
              fontSize: 13.5,
              color: Colors.white60,
              fontWeight: FontWeight.w600,
            ),
          ),
          const Spacer(),
          if (_loading)
            const Padding(
              padding: EdgeInsets.only(right: 10),
              child: SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AuroraColors.purple,
                ),
              ),
            ),
          GlassIconButton(
            icon: Icons.lyrics_outlined,
            size: 36,
            iconSize: 18,
            tooltip: _settings.showLyrics
                ? 'Hide lyrics (L)'
                : 'Show lyrics (L)',
            isActive: _settings.showLyrics,
            color: _settings.showLyrics ? AuroraColors.purple : Colors.white70,
            onPressed: _toggleLyrics,
          ),
          const SizedBox(width: 6),
          GlassIconButton(
            icon: Icons.tune_rounded,
            size: 36,
            iconSize: 18,
            tooltip: 'Settings',
            onPressed: _openSettings,
          ),
        ],
      ),
    );
  }

  Widget _buildArtwork(AudioTrack? track) {
    final (colorA, colorB) = _trackColors(track);
    const size = 232.0;
    final effects = _settings.showVisualEffects && _playing;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        gradient: LinearGradient(
          colors: [colorA, colorB],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
        boxShadow: effects
            ? [
                BoxShadow(
                  color: colorA.withValues(alpha: 0.28),
                  blurRadius: 30 * _settings.visualIntensity,
                  spreadRadius: 1,
                ),
                BoxShadow(
                  color: colorB.withValues(alpha: 0.14),
                  blurRadius: 18,
                ),
              ]
            : const [
                BoxShadow(
                  color: Color(0x44000000),
                  blurRadius: 26,
                  offset: Offset(0, 14),
                ),
              ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(25),
        child: track?.albumArt != null
            ? Image.memory(
                track!.albumArt!,
                fit: BoxFit.cover,
                gaplessPlayback: true,
              )
            : Center(
                child: Icon(
                  Icons.music_note_rounded,
                  size: size * 0.34,
                  color: Colors.white.withValues(alpha: 0.55),
                ),
              ),
      ),
    );
  }

  Widget _chip(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.055),
        borderRadius: BorderRadius.circular(7),
        border: Border.all(color: Colors.white.withValues(alpha: 0.07)),
      ),
      child: Text(
        text,
        style: context.caption.copyWith(
          fontSize: 10.5,
          color: Colors.white60,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }

  Widget _buildControls(AudioTrack? track) {
    final hasPlaylist = _playlist.isNotEmpty;
    final hasCurrent = track != null;
    final repeatMode = _settings.repeatMode;
    final muted = _settings.muted || _settings.volume <= 0;

    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          GlassIconButton(
            icon: Icons.shuffle_rounded,
            size: 38,
            iconSize: 19,
            tooltip: 'Shuffle (S)',
            color: _settings.shuffle ? AuroraColors.purple : Colors.white70,
            isActive: _settings.shuffle,
            onPressed: hasPlaylist ? _toggleShuffle : null,
          ),
          const SizedBox(width: 4),
          GlassIconButton(
            icon: Icons.skip_previous_rounded,
            size: 42,
            iconSize: 26,
            tooltip: 'Previous (Ctrl+Left)',
            onPressed: hasCurrent ? _previous : null,
          ),
          const SizedBox(width: 8),
          _buildPlayButton(hasPlaylist || hasCurrent),
          const SizedBox(width: 8),
          GlassIconButton(
            icon: Icons.skip_next_rounded,
            size: 42,
            iconSize: 26,
            tooltip: 'Next (Ctrl+Right)',
            onPressed: hasCurrent ? () => _playNext() : null,
          ),
          const SizedBox(width: 4),
          GlassIconButton(
            icon: repeatMode == 2
                ? Icons.repeat_one_rounded
                : Icons.repeat_rounded,
            size: 38,
            iconSize: 19,
            tooltip: _repeatTooltip,
            color: repeatMode == 0 ? Colors.white70 : AuroraColors.purple,
            isActive: repeatMode != 0,
            onPressed: hasPlaylist ? _cycleRepeat : null,
          ),
          const SizedBox(width: 14),
          GlassIconButton(
            icon: muted ? Icons.volume_off_rounded : Icons.volume_up_rounded,
            size: 34,
            iconSize: 17,
            tooltip: muted ? 'Unmute (M)' : 'Mute (M)',
            onPressed: _toggleMute,
          ),
          const SizedBox(width: 4),
          SizedBox(
            width: 108,
            child: SliderTheme(
              data: SliderTheme.of(context).copyWith(
                activeTrackColor: AuroraColors.purple,
                inactiveTrackColor: Colors.white.withValues(alpha: 0.12),
                thumbColor: Colors.white,
                overlayColor: AuroraColors.purple.withValues(alpha: 0.16),
                thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 5),
                overlayShape: const RoundSliderOverlayShape(overlayRadius: 12),
                trackHeight: 3,
              ),
              child: Slider(
                value: muted ? 0 : _settings.volume,
                onChanged: _changeVolume,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPlayButton(bool enabled) {
    return Container(
      width: 56,
      height: 56,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: enabled
            ? const LinearGradient(
                colors: [AuroraColors.purple, Color(0xFF5B8CFF)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              )
            : const LinearGradient(
                colors: [Color(0x33FFFFFF), Color(0x14FFFFFF)],
              ),
        boxShadow: enabled && _playing && _settings.showVisualEffects
            ? [
                BoxShadow(
                  color: AuroraColors.purple.withValues(alpha: 0.38),
                  blurRadius: 22,
                ),
              ]
            : null,
      ),
      child: Material(
        color: Colors.transparent,
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: _togglePlay,
          child: Center(
            child: _loading
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.2,
                      color: Colors.white,
                    ),
                  )
                : Icon(
                    _playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                    size: 31,
                    color: enabled ? Colors.white : Colors.white38,
                  ),
          ),
        ),
      ),
    );
  }

  Widget _buildDropOverlay() {
    return Container(
      margin: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: AuroraColors.cyan.withValues(alpha: 0.45),
          width: 1.5,
        ),
      ),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: AuroraColors.cyan.withValues(alpha: 0.12),
                shape: BoxShape.circle,
                border: Border.all(
                  color: AuroraColors.cyan.withValues(alpha: 0.3),
                ),
              ),
              child: const Icon(
                Icons.file_download_outlined,
                size: 34,
                color: AuroraColors.cyan,
              ),
            ),
            const SizedBox(height: 16),
            Text('Drop to add music', style: context.title.copyWith(fontSize: 20)),
            const SizedBox(height: 5),
            Text(
              'Audio files and folders are added to your library',
              style: context.caption.copyWith(fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProgressBar extends StatefulWidget {
  const _ProgressBar({
    required this.positionListenable,
    required this.duration,
    required this.onSeek,
  });

  final ValueListenable<Duration> positionListenable;
  final Duration duration;
  final Future<void> Function(Duration) onSeek;

  @override
  State<_ProgressBar> createState() => _ProgressBarState();
}

class _ProgressBarState extends State<_ProgressBar> {
  double? _dragMs;

  String _format(Duration duration) {
    final minutes = duration.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = duration.inSeconds.remainder(60).toString().padLeft(2, '0');
    final hours = duration.inHours;
    return hours > 0 ? '$hours:$minutes:$seconds' : '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    final maxMs = widget.duration.inMilliseconds <= 0
        ? 0.0
        : widget.duration.inMilliseconds.toDouble();
    final canSeek = maxMs > 0;

    return ValueListenableBuilder<Duration>(
      valueListenable: widget.positionListenable,
      builder: (context, position, _) {
        final rawValue = _dragMs ?? position.inMilliseconds.toDouble();
        final value =
            rawValue.clamp(0.0, canSeek ? maxMs : 0.0).toDouble();
        final labelPosition = Duration(milliseconds: value.round());

        return Row(
          children: [
            SizedBox(
              width: 42,
              child: Text(
                _format(labelPosition),
                style: context.caption.copyWith(
                  fontSize: 11.5,
                  color: Colors.white60,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            Expanded(
              child: SliderTheme(
                data: SliderTheme.of(context).copyWith(
                  activeTrackColor: AuroraColors.purple,
                  inactiveTrackColor: Colors.white.withValues(alpha: 0.1),
                  thumbColor: Colors.white,
                  overlayColor: AuroraColors.purple.withValues(alpha: 0.16),
                  thumbShape:
                      const RoundSliderThumbShape(enabledThumbRadius: 6),
                  overlayShape:
                      const RoundSliderOverlayShape(overlayRadius: 14),
                  trackHeight: 3.5,
                ),
                child: Slider(
                  value: value,
                  min: 0,
                  max: canSeek ? maxMs : 1,
                  onChanged: canSeek
                      ? (next) => setState(() => _dragMs = next)
                      : null,
                  onChangeEnd: canSeek
                      ? (next) {
                          setState(() => _dragMs = null);
                          widget.onSeek(Duration(milliseconds: next.round()));
                        }
                      : null,
                ),
              ),
            ),
            SizedBox(
              width: 42,
              child: Text(
                _format(widget.duration),
                textAlign: TextAlign.right,
                style: context.caption.copyWith(
                  fontSize: 11.5,
                  color: Colors.white60,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _AuroraBackdrop extends StatelessWidget {
  const _AuroraBackdrop();

  @override
  Widget build(BuildContext context) {
    return const Positioned.fill(
      child: IgnorePointer(
        child: Stack(
          fit: StackFit.expand,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment(-0.75, -0.65),
                  radius: 1.15,
                  colors: [Color(0x307B71FF), Color(0x00000000)],
                ),
              ),
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment(0.85, 0.7),
                  radius: 1.0,
                  colors: [Color(0x1F00D4FF), Color(0x00000000)],
                ),
              ),
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment(0.1, -0.2),
                  radius: 0.85,
                  colors: [Color(0x12FF5C8A), Color(0x00000000)],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FooterLink extends StatelessWidget {
  const _FooterLink({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(5),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 2),
        child: Text(
          label,
          style: context.caption.copyWith(
            fontSize: 10.5,
            color: AuroraColors.purple.withValues(alpha: 0.85),
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }
}

class _TrackTile extends StatefulWidget {
  const _TrackTile({
    required this.track,
    required this.index,
    required this.isCurrent,
    required this.isPlaying,
    required this.colors,
    required this.durationLabel,
    required this.onTap,
    required this.onEdit,
    required this.onRemove,
  });

  final AudioTrack track;
  final int index;
  final bool isCurrent;
  final bool isPlaying;
  final (Color, Color) colors;
  final String durationLabel;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onRemove;

  @override
  State<_TrackTile> createState() => _TrackTileState();
}

class _TrackTileState extends State<_TrackTile> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final track = widget.track;
    final (colorA, colorB) = widget.colors;
    final current = widget.isCurrent;
    final showActions = _hovered || current;

    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: MouseRegion(
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: widget.onTap,
            hoverColor: Colors.transparent,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 140),
              height: 60,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              decoration: BoxDecoration(
                color: current
                    ? AuroraColors.purple.withValues(alpha: 0.13)
                    : _hovered
                        ? Colors.white.withValues(alpha: 0.06)
                        : Colors.white.withValues(alpha: 0.025),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: current
                      ? AuroraColors.purple.withValues(alpha: 0.35)
                      : _hovered
                          ? Colors.white.withValues(alpha: 0.1)
                          : Colors.transparent,
                ),
              ),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(9),
                    child: SizedBox(
                      width: 42,
                      height: 42,
                      child: track.albumArt != null
                          ? Stack(
                              fit: StackFit.expand,
                              children: [
                                Image.memory(
                                  track.albumArt!,
                                  fit: BoxFit.cover,
                                  gaplessPlayback: true,
                                ),
                                if (current)
                                  Container(
                                    color: Colors.black.withValues(alpha: 0.45),
                                    child: Icon(
                                      widget.isPlaying
                                          ? Icons.graphic_eq_rounded
                                          : Icons.pause_rounded,
                                      size: 18,
                                      color: Colors.white,
                                    ),
                                  ),
                              ],
                            )
                          : DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [colorA, colorB],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                              ),
                              child: Center(
                                child: current
                                    ? Icon(
                                        widget.isPlaying
                                            ? Icons.graphic_eq_rounded
                                            : Icons.pause_rounded,
                                        size: 18,
                                        color: Colors.white,
                                      )
                                    : Text(
                                        '${widget.index + 1}',
                                        style: const TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w700,
                                          color: Colors.white70,
                                        ),
                                      ),
                              ),
                            ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          track.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight:
                                current ? FontWeight.w700 : FontWeight.w500,
                            color: current
                                ? Colors.white
                                : Colors.white.withValues(alpha: 0.9),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          track.genre.isEmpty
                              ? track.artist
                              : '${track.artist}  ·  ${track.genre}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.caption.copyWith(fontSize: 11),
                        ),
                      ],
                    ),
                  ),
                  if (track.duration > Duration.zero)
                    Padding(
                      padding: const EdgeInsets.only(left: 6, right: 2),
                      child: Text(
                        widget.durationLabel,
                        style: context.caption.copyWith(fontSize: 10.5),
                      ),
                    ),
                  AnimatedOpacity(
                    duration: const Duration(milliseconds: 140),
                    opacity: showActions ? 1 : 0.3,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        GlassIconButton(
                          icon: Icons.edit_outlined,
                          size: 28,
                          iconSize: 14,
                          tooltip: 'Edit metadata',
                          color: Colors.white60,
                          onPressed: widget.onEdit,
                        ),
                        const SizedBox(width: 3),
                        GlassIconButton(
                          icon: Icons.close_rounded,
                          size: 28,
                          iconSize: 14,
                          tooltip: 'Remove from library',
                          color: Colors.white38,
                          onPressed: widget.onRemove,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
