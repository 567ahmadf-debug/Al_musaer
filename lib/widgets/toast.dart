import 'dart:async';
import 'package:flutter/material.dart';
import '../core/nav.dart';
import '../core/theme.dart';

/// رسالة قصيرة تظهر فوق كل شيء (حتى فوق النوافذ السفلية) كما في HTML
void toast(String msg) {
  final overlay = navigatorKey.currentState?.overlay;
  if (overlay == null) return;
  late OverlayEntry entry;
  entry = OverlayEntry(
    builder: (_) => Positioned(
      left: 0,
      right: 0,
      bottom: 100,
      child: IgnorePointer(
        child: Center(
          child: Material(
            color: Colors.transparent,
            child: Container(
              constraints: const BoxConstraints(maxWidth: 340),
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
              decoration: BoxDecoration(color: const Color(0xFF203A31), borderRadius: BorderRadius.circular(12)),
              child: Text(msg, textAlign: TextAlign.center, style: ts(13, w: 800, color: Colors.white)),
            ),
          ),
        ),
      ),
    ),
  );
  overlay.insert(entry);
  Timer(const Duration(milliseconds: 2300), () {
    if (entry.mounted) entry.remove();
  });
}
