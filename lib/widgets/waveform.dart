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
  final List<double> _levels = List<double>.filled(_barCount, 0);
  Timer? _timer;
  double _phase = 0;

  @override
  void initState() {
    super.initState();
    _resetIdle();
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
        _resetIdle();
      }
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _resetIdle() {
    for (var i = 0; i < _barCount; i++) {
      _levels[i] = 0.22 + (i % 5) * 0.09;
    }
  }

  void _syncTimer() {
    if (_timer != null) return;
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

    final active = widget.playing;
    return RepaintBoundary(
      child: SizedBox(
        height: 52,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: List.generate(_barCount, (index) {
            final level = active
                ? _levels[index]
                : 0.22 + (index % 5) * 0.09;
            final height = (level * 46).clamp(3.0, 48.0);

            return AnimatedContainer(
              duration: const Duration(milliseconds: 90),
              curve: Curves.easeOut,
              margin: const EdgeInsets.symmetric(horizontal: 1.75),
              width: 3.5,
              height: height,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(2),
                gradient: LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  colors: [
                    widget.colorA.withValues(alpha: active ? 1 : 0.32),
                    widget.colorB.withValues(alpha: active ? 1 : 0.32),
                  ],
                ),
                boxShadow: active && widget.effectsEnabled
                    ? [
                        BoxShadow(
                          color: widget.colorA.withValues(alpha: 0.28),
                          blurRadius: 7,
                        ),
                      ]
                    : null,
              ),
            );
          }),
        ),
      ),
    );
  }
}
