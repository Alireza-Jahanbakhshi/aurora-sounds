import 'package:flutter/material.dart';

import '../app/theme.dart';

enum ToastKind { info, success, error }

void showToast(
  BuildContext context, {
  required String title,
  String? message,
  ToastKind kind = ToastKind.info,
  int seconds = 3,
}) {
  final messenger = ScaffoldMessenger.of(context);

  final (IconData icon, Color color) = switch (kind) {
    ToastKind.info => (Icons.info_outline_rounded, AuroraColors.purple),
    ToastKind.success => (
        Icons.check_circle_outline_rounded,
        const Color(0xFF38C976),
      ),
    ToastKind.error => (Icons.error_outline_rounded, const Color(0xFFFF6B6B)),
  };

  final hasMessage = message != null && message.trim().isNotEmpty;

  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        duration: Duration(seconds: seconds),
        margin: const EdgeInsets.fromLTRB(18, 0, 18, 18),
        padding: EdgeInsets.zero,
        backgroundColor: Colors.transparent,
        elevation: 0,
        content: Material(
          color: Colors.transparent,
          child: Container(
            padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
            decoration: BoxDecoration(
              color: const Color(0xF2181B2E),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0x1FFFFFFF)),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x55000000),
                  blurRadius: 24,
                  offset: Offset(0, 8),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Icon(icon, size: 18, color: color),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                      if (hasMessage)
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Text(
                            message,
                            style: const TextStyle(
                              fontSize: 12,
                              height: 1.4,
                              color: AuroraColors.textMuted,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                InkWell(
                  onTap: messenger.hideCurrentSnackBar,
                  borderRadius: BorderRadius.circular(8),
                  child: const Padding(
                    padding: EdgeInsets.all(6),
                    child: Icon(Icons.close_rounded, size: 16, color: Colors.white38),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
}
