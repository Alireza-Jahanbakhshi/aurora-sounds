import 'package:flutter/material.dart';

import '../app/theme.dart';
import '../models/app_settings.dart';
import 'glass.dart';

class SettingsDialog extends StatefulWidget {
  const SettingsDialog({super.key, required this.settings});

  final AppSettings settings;

  @override
  State<SettingsDialog> createState() => _SettingsDialogState();
}

class _SettingsDialogState extends State<SettingsDialog> {
  late AppSettings _draft;

  @override
  void initState() {
    super.initState();
    _draft = widget.settings;
  }

  void _update(AppSettings next) {
    setState(() => _draft = next);
  }

  void _save() {
    Navigator.of(context).pop(_draft);
  }

  @override
  Widget build(BuildContext context) {
    final maxHeight = MediaQuery.sizeOf(context).height - 80;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(24),
      child: GlassPanel(
        width: 560,
        padding: EdgeInsets.zero,
        radius: 22,
        blur: 40,
        backgroundColor: const Color(0xF2141628),
        borderColor: const Color(0x1FFFFFFF),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: maxHeight),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(22, 18, 14, 14),
                child: Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: AuroraColors.purple.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: const Icon(
                        Icons.tune_rounded,
                        color: AuroraColors.purple,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Settings', style: context.title),
                          Text(
                            'Playback, appearance and lyrics',
                            style: context.caption,
                          ),
                        ],
                      ),
                    ),
                    GlassIconButton(
                      icon: Icons.close_rounded,
                      size: 34,
                      iconSize: 17,
                      tooltip: 'Close',
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(22, 18, 22, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const _SectionLabel('Playback'),
                      _ToggleRow(
                        title: 'Auto-play on startup',
                        subtitle: 'Start the first track when the app opens',
                        value: _draft.autoPlay,
                        onChanged: (value) =>
                            _update(_draft.copyWith(autoPlay: value)),
                      ),
                      const SizedBox(height: 14),
                      const _SectionLabel('Appearance'),
                      _ToggleRow(
                        title: 'Waveform',
                        subtitle: 'Show the animated waveform while playing',
                        value: _draft.showWaveform,
                        onChanged: (value) =>
                            _update(_draft.copyWith(showWaveform: value)),
                      ),
                      _ToggleRow(
                        title: 'Visual effects',
                        subtitle: 'Artwork glow and subtle shadows',
                        value: _draft.showVisualEffects,
                        onChanged: (value) =>
                            _update(_draft.copyWith(showVisualEffects: value)),
                      ),
                      if (_draft.showVisualEffects)
                        _SliderRow(
                          label: 'Effect intensity',
                          valueLabel: '${(_draft.visualIntensity * 100).round()}%',
                          value: _draft.visualIntensity,
                          min: 0.2,
                          max: 2.0,
                          divisions: 9,
                          onChanged: (value) => _update(
                            _draft.copyWith(visualIntensity: value),
                          ),
                        ),
                      const SizedBox(height: 14),
                      const _SectionLabel('Lyrics'),
                      _ToggleRow(
                        title: 'Show lyrics panel',
                        subtitle: 'Display lyrics under the artwork',
                        value: _draft.showLyrics,
                        onChanged: (value) =>
                            _update(_draft.copyWith(showLyrics: value)),
                      ),
                      _ToggleRow(
                        title: 'Auto-scroll',
                        subtitle: 'Keep the active line centered while playing',
                        value: _draft.lyricsAutoScroll,
                        onChanged: (value) => _update(
                          _draft.copyWith(lyricsAutoScroll: value),
                        ),
                      ),
                      _ToggleRow(
                        title: 'Show timestamps',
                        subtitle: 'Show the time next to each synced line',
                        value: _draft.lyricsShowTimestamps,
                        onChanged: (value) => _update(
                          _draft.copyWith(lyricsShowTimestamps: value),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Text alignment',
                                    style: context.body.copyWith(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                  Text(
                                    'Align lyric lines to the left or center',
                                    style: context.caption,
                                  ),
                                ],
                              ),
                            ),
                            SegmentedButton<bool>(
                              showSelectedIcon: false,
                              style: ButtonStyle(
                                visualDensity: VisualDensity.compact,
                                side: WidgetStateProperty.all(
                                  const BorderSide(color: Color(0x1FFFFFFF)),
                                ),
                                backgroundColor: WidgetStateProperty.resolveWith(
                                  (states) => states.contains(WidgetState.selected)
                                      ? AuroraColors.purple.withValues(alpha: 0.24)
                                      : Colors.white.withValues(alpha: 0.04),
                                ),
                                foregroundColor: WidgetStateProperty.resolveWith(
                                  (states) => states.contains(WidgetState.selected)
                                      ? Colors.white
                                      : Colors.white54,
                                ),
                                textStyle: WidgetStateProperty.all(
                                  const TextStyle(fontSize: 12),
                                ),
                              ),
                              segments: const [
                                ButtonSegment(
                                  value: false,
                                  label: Text('Left'),
                                  icon: Icon(Icons.format_align_left_rounded, size: 15),
                                ),
                                ButtonSegment(
                                  value: true,
                                  label: Text('Center'),
                                  icon: Icon(
                                    Icons.format_align_center_rounded,
                                    size: 15,
                                  ),
                                ),
                              ],
                              selected: {_draft.lyricsCentered},
                              onSelectionChanged: (selection) => _update(
                                _draft.copyWith(lyricsCentered: selection.first),
                              ),
                            ),
                          ],
                        ),
                      ),
                      _SliderRow(
                        label: 'Text size',
                        valueLabel: _draft.lyricsFontSize.round().toString(),
                        value: _draft.lyricsFontSize,
                        min: 13,
                        max: 19,
                        divisions: 6,
                        onChanged: (value) => _update(
                          _draft.copyWith(lyricsFontSize: value),
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                  ),
                ),
              ),
              const Divider(height: 1),
              Padding(
                padding: const EdgeInsets.fromLTRB(22, 12, 16, 14),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Settings are stored on this device.',
                        style: context.caption,
                      ),
                    ),
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Cancel'),
                    ),
                    const SizedBox(width: 6),
                    FilledButton.icon(
                      onPressed: _save,
                      icon: const Icon(Icons.check_rounded, size: 17),
                      label: const Text('Save'),
                      style: FilledButton.styleFrom(
                        backgroundColor: AuroraColors.purple,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 11,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        textStyle: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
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
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Text(
        text.toUpperCase(),
        style: context.caption.copyWith(
          color: AuroraColors.purple,
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.1,
        ),
      ),
    );
  }
}

class _ToggleRow extends StatelessWidget {
  const _ToggleRow({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: SwitchListTile(
        contentPadding: EdgeInsets.zero,
        dense: true,
        visualDensity: VisualDensity.compact,
        title: Text(
          title,
          style: context.body.copyWith(
            color: Colors.white,
            fontWeight: FontWeight.w500,
            fontSize: 13.5,
          ),
        ),
        subtitle: Text(subtitle, style: context.caption),
        value: value,
        onChanged: onChanged,
        activeThumbColor: Colors.white,
        activeTrackColor: AuroraColors.purple,
        inactiveThumbColor: Colors.white54,
        inactiveTrackColor: Colors.white12,
      ),
    );
  }
}

class _SliderRow extends StatelessWidget {
  const _SliderRow({
    required this.label,
    required this.valueLabel,
    required this.value,
    required this.min,
    required this.max,
    required this.divisions,
    required this.onChanged,
  });

  final String label;
  final String valueLabel;
  final double value;
  final double min;
  final double max;
  final int divisions;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 2),
      child: Row(
        children: [
          SizedBox(
            width: 130,
            child: Text(label, style: context.body.copyWith(fontSize: 13)),
          ),
          Expanded(
            child: SliderTheme(
              data: SliderTheme.of(context).copyWith(
                activeTrackColor: AuroraColors.purple,
                inactiveTrackColor: Colors.white12,
                thumbColor: Colors.white,
                overlayColor: AuroraColors.purple.withValues(alpha: 0.18),
                trackHeight: 3,
                thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
              ),
              child: Slider(
                value: value,
                min: min,
                max: max,
                divisions: divisions,
                onChanged: onChanged,
              ),
            ),
          ),
          SizedBox(
            width: 42,
            child: Text(
              valueLabel,
              textAlign: TextAlign.right,
              style: context.caption,
            ),
          ),
        ],
      ),
    );
  }
}
