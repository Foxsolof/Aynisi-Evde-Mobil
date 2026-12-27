import 'package:flutter/material.dart';

class Renkler {
  static const ana = Color(0xFFC8502F);
  static const yazi = Color(0xFF4A342B);
  static const zemin = Color(0xFFFFF8F2);
  static const cizgi = Color(0xFFEDDFD3);
}

final ThemeData uygulamaTemasi = ThemeData(
  colorScheme: ColorScheme.fromSeed(seedColor: Renkler.ana),
  scaffoldBackgroundColor: Renkler.zemin,
  appBarTheme: const AppBarTheme(
    centerTitle: true,
    backgroundColor: Renkler.zemin,
    foregroundColor: Renkler.yazi,
    scrolledUnderElevation: 0,
  ),
  inputDecorationTheme: InputDecorationTheme(
    filled: true,
    fillColor: Colors.white,
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: Renkler.cizgi),
    ),
  ),
);
