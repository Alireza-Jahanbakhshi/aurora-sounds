import 'package:flutter/material.dart';

import '../app/theme.dart';
import '../models/lyrics.dart';
import 'glass.dart';

class LyricsPanel extends StatefulWidget {
  const LyricsPanel({
    super.key,
    required this.lyrics,
    required this.currentIndex,
    required this.fontSize,
    required this.showTimestamps,
    required this.autoScroll,
    required this.centered,
    required this.onSeek,
    required this.onEdit,
    required this.onAutoScrollChanged,
    required this.onShowTimestampsChanged,
    required this.onFontSizeChanged,
    required this.onCenteredChanged,
  });

  final Lyrics lyrics;
  final int currentIndex;
  final double fontSize;
  final bool showTimestamps;
  final bool autoScroll;
  final bool centered;
  final void Function(Duration position) onSeek;
  final VoidCallback onEdit;
  final ValueChanged<bool> onAutoScrollChanged;
  final ValueChanged<bool> onShowTimestampsChanged;
  final ValueChanged<double> onFontSizeChanged;
  final ValueChanged<bool> onCenteredChanged;

  @override
  State<LyricsPanel> createState() => _LyricsPanelState();
}

class _LyricsPanelState extends State<LyricsPanel> {
  final ScrollController _scrollController = ScrollController();
  final GlobalKey _scrollViewKey = GlobalKey();
  late List<GlobalKey> _lineKeys;

  @override
  void initState() {
    super.initState();
    _lineKeys = _buildKeys();
    if (widget.currentIndex >= 0) _scheduleScroll(animate: false);
  }

  @override
  void didUpdateWidget(covariant LyricsPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.lyrics != widget.lyrics) {
      _lineKeys = _buildKeys();
      if (widget.currentIndex >= 0) {
        _scheduleScroll(animate: false);
      } else {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && _scrollController.hasClients) {
            _scrollController.jumpTo(0);
          }
        });
      }
    } else if (oldWidget.currentIndex != widget.currentIndex ||
        (!oldWidget.autoScroll && widget.autoScroll)) {
      _scheduleScroll();
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  List<GlobalKey> _buildKeys() {
    return List<GlobalKey>.generate(
      widget.lyrics.lines.length,
      (_) => GlobalKey(),
    );
  }

  void _scheduleScroll({bool animate = true}) {
    if (!widget.autoScroll || widget.currentIndex < 0) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final index = widget.currentIndex;
      if (index < 0 || index >= _lineKeys.length) return;
      if (!_scrollController.hasClients) return;

      final lineContext = _lineKeys[index].currentContext;
      final viewContext = _scrollViewKey.currentContext;
      if (lineContext == null || viewContext == null) return;

      final lineObject = lineContext.findRenderObject();
      final viewObject = viewContext.findRenderObject();
      if (lineObject is! RenderBox ||
          viewObject is! RenderBox ||
          !lineObject.hasSize ||
          !viewObject.hasSize) {
        return;
      }

      final position = _scrollController.position;
      final lineTop = lineObject
          .localToGlobal(Offset.zero, ancestor: viewObject)
          .dy;
      final contentCenter = lineTop +
          _scrollController.offset +
          lineObject.size.height / 2;
      final target = (contentCenter - position.viewportDimension * 0.42)
          .clamp(0.0, position.maxScrollExtent)
          .toDouble();

      if ((position.pixels - target).abs() < 1) return;
      if (animate) {
        _scrollController.animateTo(
          target,
          duration: const Duration(milliseconds: 360),
          curve: Curves.easeOutCubic,
        );
      } else {
        _scrollController.jumpTo(target);
      }
    });
  }

  String _formatTimestamp(Duration duration) {
    final minutes = duration.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = duration.inSeconds.remainder(60).toString().padLeft(2, '0');
    final hours = duration.inHours;
    return hours > 0 ? '$hours:$minutes:$seconds' : '$minutes:$seconds';
  }

  void _onMenuSelected(String value) {
    switch (value) {
      case 'autoscroll':
        widget.onAutoScrollChanged(!widget.autoScroll);
      case 'timestamps':
        widget.onShowTimestampsChanged(!widget.showTimestamps);
      case 'align':
        widget.onCenteredChanged(!widget.centered);
      case 'size_small':
        widget.onFontSizeChanged(13);
      case 'size_medium':
        widget.onFontSizeChanged(15);
      case 'size_large':
        widget.onFontSizeChanged(18);
    }
  }

  PopupMenuItem<String> _menuItem({
    required String value,
    required String label,
    required IconData icon,
    bool checked = false,
  }) {
    return PopupMenuItem<String>(
      value: value,
      height: 40,
      child: Row(
        children: [
          Icon(icon, size: 17, color: checked ? AuroraColors.purple : Colors.white54),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 13,
                color: checked ? Colors.white : AuroraColors.textSecondary,
              ),
            ),
          ),
          if (checked)
            const Icon(Icons.check_rounded, size: 16, color: AuroraColors.purple),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final lyrics = widget.lyrics;
    final badgeText = lyrics.isSynced
        ? (lyrics.source.isEmpty ? 'Synced' : lyrics.source)
        : 'Unsynced';

    return GlassPanel(
      padding: const EdgeInsets.fromLTRB(14, 10, 10, 10),
      radius: 18,
      height: 236,
      blur: 0,
      borderColor: AuroraColors.purple.withValues(alpha: 0.18),
      backgroundColor: const Color(0xC0111425),
      boxShadow: const [],
      child: Column(
        children: [
          SizedBox(
            height: 30,
            child: Row(
              children: [
                const Icon(
                  Icons.lyrics_rounded,
                  size: 17,
                  color: AuroraColors.purple,
                ),
                const SizedBox(width: 8),
                Text(
                  'Lyrics',
                  style: context.subtitle.copyWith(fontSize: 13),
                ),
                const SizedBox(width: 8),
                if (!lyrics.isEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                    decoration: BoxDecoration(
                      color: (lyrics.isSynced
                              ? AuroraColors.cyan
                              : Colors.white)
                          .withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      badgeText,
                      style: context.caption.copyWith(
                        fontSize: 10,
                        color: lyrics.isSynced
                            ? AuroraColors.cyan
                            : Colors.white54,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                const Spacer(),
                GlassIconButton(
                  icon: Icons.edit_outlined,
                  size: 28,
                  iconSize: 14,
                  tooltip: 'Edit lyrics',
                  color: Colors.white60,
                  onPressed: widget.onEdit,
                ),
                const SizedBox(width: 4),
                PopupMenuButton<String>(
                  tooltip: 'Lyrics options',
                  color: const Color(0xFF1B1E33),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: const BorderSide(color: Color(0x1FFFFFFF)),
                  ),
                  padding: EdgeInsets.zero,
                  onSelected: _onMenuSelected,
                  itemBuilder: (_) => [
                    _menuItem(
                      value: 'autoscroll',
                      label: 'Auto-scroll',
                      icon: Icons.vertical_align_center_rounded,
                      checked: widget.autoScroll,
                    ),
                    _menuItem(
                      value: 'timestamps',
                      label: 'Show timestamps',
                      icon: Icons.schedule_rounded,
                      checked: widget.showTimestamps,
                    ),
                    _menuItem(
                      value: 'align',
                      label: 'Center lines',
                      icon: Icons.format_align_center_rounded,
                      checked: widget.centered,
                    ),
                    const PopupMenuDivider(height: 9),
                    _menuItem(
                      value: 'size_small',
                      label: 'Small text',
                      icon: Icons.text_fields_rounded,
                      checked: widget.fontSize <= 13.5,
                    ),
                    _menuItem(
                      value: 'size_medium',
                      label: 'Medium text',
                      icon: Icons.text_fields_rounded,
                      checked:
                          widget.fontSize > 13.5 && widget.fontSize <= 16.5,
                    ),
                    _menuItem(
                      value: 'size_large',
                      label: 'Large text',
                      icon: Icons.text_fields_rounded,
                      checked: widget.fontSize > 16.5,
                    ),
                  ],
                  child: const Padding(
                    padding: EdgeInsets.all(6),
                    child: Icon(
                      Icons.tune_rounded,
                      size: 17,
                      color: Colors.white54,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 4),
          Expanded(
            child: lyrics.isEmpty
                ? _buildEmpty(context)
                : lyrics.isSynced
                    ? _buildSynced(context, lyrics)
                    : _buildPlain(context, lyrics),
          ),
        ],
      ),
    );
  }

  Widget _buildEmpty(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.lyrics_outlined,
            size: 26,
            color: Colors.white24,
          ),
          const SizedBox(height: 6),
          Text(
            'No lyrics for this track',
            style: context.body.copyWith(color: Colors.white38, fontSize: 12.5),
          ),
          const SizedBox(height: 4),
          TextButton(
            onPressed: widget.onEdit,
            style: TextButton.styleFrom(
              minimumSize: const Size(0, 30),
              padding: const EdgeInsets.symmetric(horizontal: 12),
              foregroundColor: AuroraColors.purple,
            ),
            child: const Text('Add lyrics', style: TextStyle(fontSize: 12.5)),
          ),
        ],
      ),
    );
  }

  Widget _buildPlain(BuildContext context, Lyrics lyrics) {
    return Scrollbar(
      controller: _scrollController,
      child: SingleChildScrollView(
        key: _scrollViewKey,
        controller: _scrollController,
        padding: const EdgeInsets.fromLTRB(8, 6, 10, 8),
        physics: const BouncingScrollPhysics(),
        child: SizedBox(
          width: double.infinity,
          child: Text(
            lyrics.plainText,
            textAlign: widget.centered ? TextAlign.center : TextAlign.left,
            style: context.body.copyWith(
              fontSize: widget.fontSize,
              height: 1.75,
              color: Colors.white70,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSynced(BuildContext context, Lyrics lyrics) {
    return Scrollbar(
      controller: _scrollController,
      child: SingleChildScrollView(
        key: _scrollViewKey,
        controller: _scrollController,
        padding: const EdgeInsets.fromLTRB(2, 4, 8, 10),
        physics: const BouncingScrollPhysics(),
        child: Column(
          crossAxisAlignment: widget.centered
              ? CrossAxisAlignment.center
              : CrossAxisAlignment.start,
          children: List.generate(lyrics.lines.length, (index) {
            final line = lyrics.lines[index];
            final isCurrent = index == widget.currentIndex;
            final isPassed =
                widget.currentIndex >= 0 && index < widget.currentIndex;
            final alignment = widget.centered
                ? CrossAxisAlignment.center
                : CrossAxisAlignment.start;

            return Padding(
              key: _lineKeys[index],
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: MouseRegion(
                cursor: SystemMouseCursors.click,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => widget.onSeek(line.timestamp),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    curve: Curves.easeOut,
                    width: double.infinity,
                    padding: EdgeInsets.symmetric(
                      vertical: isCurrent ? 7 : 5,
                      horizontal: 10,
                    ),
                    decoration: BoxDecoration(
                      color: isCurrent
                          ? AuroraColors.purple.withValues(alpha: 0.18)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: isCurrent
                            ? AuroraColors.purple.withValues(alpha: 0.32)
                            : Colors.transparent,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: alignment,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (widget.showTimestamps)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 1),
                            child: Text(
                              _formatTimestamp(line.timestamp),
                              style: context.caption.copyWith(
                                fontSize: 10,
                                letterSpacing: 0.3,
                                color: isCurrent
                                    ? AuroraColors.cyan
                                    : Colors.white24,
                              ),
                            ),
                          ),
                        SizedBox(
                          width: double.infinity,
                          child: AnimatedDefaultTextStyle(
                            duration: const Duration(milliseconds: 180),
                            style: TextStyle(
                              fontSize: isCurrent
                                  ? widget.fontSize + 1.5
                                  : widget.fontSize,
                              fontWeight:
                                  isCurrent ? FontWeight.w700 : FontWeight.w400,
                              height: 1.45,
                              color: isCurrent
                                  ? Colors.white
                                  : (isPassed
                                      ? Colors.white38
                                      : Colors.white60),
                            ),
                            textAlign: widget.centered
                                ? TextAlign.center
                                : TextAlign.left,
                            child: Text(line.text),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }),
        ),
      ),
    );
  }
}
