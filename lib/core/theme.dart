import 'package:flutter/material.dart';

/// ألوان مطابقة لمتغيرات CSS في ملف HTML
class C {
  static const bg = Color(0xFFF5F7F6);
  static const surface = Colors.white;
  static const ink = Color(0xFF182B27);
  static const muted = Color(0xFF71817C);
  static const line = Color(0xFFE5ECE8);
  static const green = Color(0xFF16866B);
  static const green2 = Color(0xFFE5F4EE);
  static const orange = Color(0xFFF0A34A);
  static const red = Color(0xFFD9534F);
  static const deep = Color(0xFF155D4D);
  static const shadowColor = Color(0x10193D30);
}

const List<BoxShadow> kShadow = [BoxShadow(color: C.shadowColor, blurRadius: 28, offset: Offset(0, 8))];
const List<BoxShadow> kSoftShadow = [BoxShadow(color: Color(0x08193D30), blurRadius: 12, offset: Offset(0, 3))];

/// نمط نص بخط Cairo مع وزن متغيّر (الخط المضمّن متغيّر الوزن)
TextStyle ts(double size, {int w = 500, Color color = C.ink, double? height}) => TextStyle(
      fontFamily: 'Cairo',
      fontSize: size,
      color: color,
      height: height,
      fontWeight: FontWeight.values[(w ~/ 100) - 1],
      fontVariations: [FontVariation('wght', w.toDouble())],
    );

ThemeData buildTheme() => ThemeData(
      useMaterial3: true,
      fontFamily: 'Cairo',
      scaffoldBackgroundColor: C.bg,
      colorScheme: ColorScheme.fromSeed(seedColor: C.green, primary: C.green, surface: Colors.white),
      textSelectionTheme: const TextSelectionThemeData(cursorColor: C.green),
    );
