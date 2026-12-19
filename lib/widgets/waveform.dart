import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../app/theme.dart';

class WaveformView extends StatefulWidget {
  const WaveformView({
    super.key,
    required this.enabled,
    required this.playing,
    required this.effectsEnabled,
    required this.intensity,
    required this.colorA,
    required this.colorB,
    required this.placeholder,
  });

  final bool enabled;
  final bool playing;
  final bool effectsEnabled;
  final double intensity;
  final Color colorA;
  final Color colorB;
  final String placeholder;

  @override
  State<WaveformView> createState() => _WaveformViewState();
}

class _WaveformViewState extends State<WaveformView> {
  static const int _barCount = 36;

  final Random _random = Random(11);
  late final List<double> _levels;
  Timer? _timer;
  double _phase = 0;

  @override
  void initState() {
    super.initState();
    _levels = _idleLevels();
    _syncTimer();
  }

  @override
  void didUpdateWidget(covariant WaveformView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.playing != widget.playing ||
        oldWidget.enabled != widget.enabled) {
      if (widget.enabled && widget.playing) {
        _syncTimer();
      } else {
        _timer?.cancel();
        _timer = null;
        _levels.setAll(0, _idleLevels());
      }
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  List<double> _idleLevels() {
    return List<double>.generate(
      _barCount,
      (index) => 0.22 + (index % 5) * 0.09,
    );
  }

  void _syncTimer() {
    if (!widget.enabled || !widget.playing || _timer != null) return;
    _timer = Timer.periodic(const Duration(milliseconds: 90), (_) {
      if (!mounted) return;
      setState(() {
        _phase += 0.34;
        for (var i = 0; i < _barCount; i++) {
          final wave = sin(_phase + i * 0.41) * 0.5 + 0.5;
          final jitter = _random.nextDouble() * 0.22;
          final level = (wave * 0.78 + jitter) * widget.intensity;
          _levels[i] = level.clamp(0.08, 1.0);
        }
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled) {
      return SizedBox(
        height: 52,
        child: Center(
          child: Text(
            widget.placeholder,
            style: context.caption.copyWith(fontSize: 12, color: Colors.white38),
          ),
        ),
      );
    }

    return RepaintBoundary(
      child: SizedBox(
        height: 52,
        child: CustomPaint(
          size: const Size(double.infinity, 52),
          painter: _WavePainter(
            levels: List<double>.of(_levels),
            colorA: widget.colorA,
            colorB: widget.colorB,
            active: widget.playing,
            glow: widget.effectsEnabled && widget.playing,
          ),
        ),
      ),
    );
  }
}

class _WavePainter extends CustomPainter {
  _WavePainter({
    required this.levels,
    required this.colorA,
    required this.colorB,
    required this.active,
    required this.glow,
  });

  final List<double> levels;
  final Color colorA;
  final Color colorB;
  final bool active;
  final bool glow;

  @override
  void paint(Canvas canvas, Size size) {
    final count = levels.length;
    const barWidth = 3.5;
    const gap = 3.5;
    final totalWidth = count * barWidth + (count - 1) * gap;
    final startX = (size.width - totalWidth) / 2;
    final centerY = size.height / 2;

    final paint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.bottomCenter,
        end: Alignment.topCenter,
        colors: active
            ? [colorA, colorB]
            : [
                colorA.withValues(alpha: 0.32),
                colorB.withValues(alpha: 0.32),
              ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height))
      ..isAntiAlias = true;

    for (var i = 0; i < count; i++) {
      final barHeight = (levels[i] * 46).clamp(3.0, 48.0);
      final left = startX + i * (barWidth + gap);
      final rect = Rect.fromLTWH(
        left,
        centerY - barHeight / 2,
        barWidth,
        barHeight,
      );
      final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(2));
      if (glow) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            rect.inflate(1.2),
            const Radius.circular(3),
          ),
          Paint()..color = colorA.withValues(alpha: 0.16),
        );
      }
      canvas.drawRRect(rrect, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _WavePainter oldDelegate) {
    return active ||
        oldDelegate.active != active ||
        oldDelegate.colorA != colorA ||
        oldDelegate.colorB != colorB ||
        oldDelegate.levels != levels;
  }
}
