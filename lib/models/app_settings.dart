import 'package:shared_preferences/shared_preferences.dart';

class AppSettings {
  const AppSettings({
    this.volume = 0.8,
    this.shuffle = false,
    this.repeatMode = 0,
    this.muted = false,
    this.sidebarOpen = true,
    this.sort = 'Title',
    this.ascending = true,
    this.showWaveform = true,
    this.showVisualEffects = true,
    this.visualIntensity = 1.0,
    this.showLyrics = true,
    this.autoPlay = true,
    this.lyricsAutoScroll = true,
    this.lyricsShowTimestamps = true,
    this.lyricsFontSize = 15,
    this.lyricsCentered = true,
  });

  final double volume;
  final bool shuffle;
  final int repeatMode;
  final bool muted;
  final bool sidebarOpen;
  final String sort;
  final bool ascending;
  final bool showWaveform;
  final bool showVisualEffects;
  final double visualIntensity;
  final bool showLyrics;
  final bool autoPlay;
  final bool lyricsAutoScroll;
  final bool lyricsShowTimestamps;
  final double lyricsFontSize;
  final bool lyricsCentered;

  AppSettings copyWith({
    double? volume,
    bool? shuffle,
    int? repeatMode,
    bool? muted,
    bool? sidebarOpen,
    String? sort,
    bool? ascending,
    bool? showWaveform,
    bool? showVisualEffects,
    double? visualIntensity,
    bool? showLyrics,
    bool? autoPlay,
    bool? lyricsAutoScroll,
    bool? lyricsShowTimestamps,
    double? lyricsFontSize,
    bool? lyricsCentered,
  }) {
    return AppSettings(
      volume: volume ?? this.volume,
      shuffle: shuffle ?? this.shuffle,
      repeatMode: repeatMode ?? this.repeatMode,
      muted: muted ?? this.muted,
      sidebarOpen: sidebarOpen ?? this.sidebarOpen,
      sort: sort ?? this.sort,
      ascending: ascending ?? this.ascending,
      showWaveform: showWaveform ?? this.showWaveform,
      showVisualEffects: showVisualEffects ?? this.showVisualEffects,
      visualIntensity: visualIntensity ?? this.visualIntensity,
      showLyrics: showLyrics ?? this.showLyrics,
      autoPlay: autoPlay ?? this.autoPlay,
      lyricsAutoScroll: lyricsAutoScroll ?? this.lyricsAutoScroll,
      lyricsShowTimestamps:
          lyricsShowTimestamps ?? this.lyricsShowTimestamps,
      lyricsFontSize: lyricsFontSize ?? this.lyricsFontSize,
      lyricsCentered: lyricsCentered ?? this.lyricsCentered,
    );
  }

  static Future<AppSettings> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return AppSettings(
        volume: (prefs.getDouble('aurora_volume') ?? 0.8).clamp(0.0, 1.0),
        shuffle: prefs.getBool('aurora_shuffle') ?? false,
        repeatMode: (prefs.getInt('aurora_repeat_mode') ?? 0).clamp(0, 2),
        muted: prefs.getBool('aurora_muted') ?? false,
        sidebarOpen: prefs.getBool('aurora_sidebar_open') ?? true,
        sort: prefs.getString('aurora_sort') ?? 'Title',
        ascending: prefs.getBool('aurora_ascending') ?? true,
        showWaveform: prefs.getBool('aurora_show_waveform') ?? true,
        showVisualEffects:
            prefs.getBool('aurora_show_visual_effects') ?? true,
        visualIntensity:
            (prefs.getDouble('aurora_visual_intensity') ?? 1.0).clamp(0.2, 2.0),
        showLyrics: prefs.getBool('aurora_show_lyrics') ?? true,
        autoPlay: prefs.getBool('aurora_auto_play') ?? true,
        lyricsAutoScroll: prefs.getBool('aurora_lyrics_autoscroll') ?? true,
        lyricsShowTimestamps:
            prefs.getBool('aurora_lyrics_timestamps') ?? true,
        lyricsFontSize:
            (prefs.getDouble('aurora_lyrics_font_size') ?? 15).clamp(12.0, 20.0),
        lyricsCentered: prefs.getBool('aurora_lyrics_centered') ?? true,
      );
    } catch (_) {
      return const AppSettings();
    }
  }

  Future<void> save() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setDouble('aurora_volume', volume);
      await prefs.setBool('aurora_shuffle', shuffle);
      await prefs.setInt('aurora_repeat_mode', repeatMode);
      await prefs.setBool('aurora_muted', muted);
      await prefs.setBool('aurora_sidebar_open', sidebarOpen);
      await prefs.setString('aurora_sort', sort);
      await prefs.setBool('aurora_ascending', ascending);
      await prefs.setBool('aurora_show_waveform', showWaveform);
      await prefs.setBool('aurora_show_visual_effects', showVisualEffects);
      await prefs.setDouble('aurora_visual_intensity', visualIntensity);
      await prefs.setBool('aurora_show_lyrics', showLyrics);
      await prefs.setBool('aurora_auto_play', autoPlay);
      await prefs.setBool('aurora_lyrics_autoscroll', lyricsAutoScroll);
      await prefs.setBool('aurora_lyrics_timestamps', lyricsShowTimestamps);
      await prefs.setDouble('aurora_lyrics_font_size', lyricsFontSize);
      await prefs.setBool('aurora_lyrics_centered', lyricsCentered);
    } catch (_) {}
  }
}
