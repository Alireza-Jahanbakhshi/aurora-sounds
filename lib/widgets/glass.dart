import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../app/theme.dart';

class GlassPanel extends StatelessWidget {
  const GlassPanel({
    super.key,
    required this.child,
    this.blur = 32,
    this.radius = 20,
    this.borderColor,
    this.borderWidth = 1,
    this.padding = const EdgeInsets.all(14),
    this.backgroundColor,
    this.boxShadow,
    this.width,
    this.height,
  });

  final Widget child;
  final double blur;
  final double radius;
  final Color? borderColor;
  final double borderWidth;
  final EdgeInsets padding;
  final Color? backgroundColor;
  final List<BoxShadow>? boxShadow;
  final double? width;
  final double? height;

  @override
  Widget build(BuildContext context) {
    final borderRadius = BorderRadius.circular(radius);
    final panel = Container(
      width: width,
      height: height,
      padding: padding,
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        color: backgroundColor ?? const Color(0x14FFFFFF),
        border: Border.all(
          color: borderColor ?? const Color(0x24FFFFFF),
          width: borderWidth,
        ),
        boxShadow: boxShadow ?? AuroraColors.glassShadow,
      ),
      child: child,
    );

    return ClipRRect(
      borderRadius: borderRadius,
      child: blur <= 0
          ? panel
          : BackdropFilter(
              filter: ui.ImageFilter.blur(sigmaX: blur, sigmaY: blur),
              child: panel,
            ),
    );
  }
}

class GlassIconButton extends StatefulWidget {
  const GlassIconButton({
    super.key,
    required this.icon,
    this.onPressed,
    this.size = 40,
    this.iconSize = 20,
    this.color,
    this.backgroundColor,
    this.tooltip,
    this.isLoading = false,
    this.isActive = false,
  });

  final IconData icon;
  final VoidCallback? onPressed;
  final double size;
  final double iconSize;
  final Color? color;
  final Color? backgroundColor;
  final String? tooltip;
  final bool isLoading;
  final bool isActive;

  @override
  State<GlassIconButton> createState() => _GlassIconButtonState();
}

class _GlassIconButtonState extends State<GlassIconButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null;

    final Color baseColor =
        widget.color ??
        (enabled || widget.isActive ? Colors.white70 : Colors.white24);
    final Color activeColor = widget.isActive
        ? (widget.color ?? AuroraColors.purple)
        : baseColor;

    final Color background =
        widget.backgroundColor ??
        (widget.isActive
            ? AuroraColors.purple.withValues(alpha: 0.16)
            : Colors.white.withValues(
                alpha: !enabled ? 0.02 : (_hovered ? 0.14 : 0.07),
              ));

    final Color borderColor = widget.isActive
        ? AuroraColors.purple.withValues(alpha: 0.4)
        : Colors.white.withValues(
            alpha: !enabled ? 0.04 : (_hovered ? 0.24 : 0.12),
          );

    final button = MouseRegion(
      cursor: enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
      onEnter: (_) {
        if (enabled) setState(() => _hovered = true);
      },
      onExit: (_) {
        if (_hovered) setState(() => _hovered = false);
      },
      child: Material(
        color: Colors.transparent,
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: widget.onPressed,
          customBorder: const CircleBorder(),
          hoverColor: Colors.transparent,
          splashColor: Colors.white12,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            curve: Curves.easeOut,
            width: widget.size,
            height: widget.size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: background,
              border: Border.all(color: borderColor, width: 1),
            ),
            child: Center(
              child: widget.isLoading
                  ? SizedBox(
                      width: widget.iconSize * 0.6,
                      height: widget.iconSize * 0.6,
                      child: const CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white70,
                      ),
                    )
                  : Icon(
                      widget.icon,
                      size: widget.iconSize,
                      color: activeColor,
                    ),
            ),
          ),
        ),
      ),
    );

    final tooltip = widget.tooltip;
    if (tooltip == null || tooltip.isEmpty) return button;
    return Tooltip(message: tooltip, child: button);
  }
}
