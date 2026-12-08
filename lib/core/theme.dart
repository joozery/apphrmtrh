import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

const brandYellow = Color(0xFFFFDB00);
const brandInk = Color(0xFF111111);
const surface = Color(0xFFF6F6F4);
const lineColor = Color(0xFFE8E8E4);
const mutedText = Color(0xFF5F5F5F);

ThemeData buildTheme() {
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(seedColor: brandYellow).copyWith(
      primary: brandInk, onPrimary: Colors.white, secondary: brandYellow, onSecondary: brandInk, surface: Colors.white,
    ),
    scaffoldBackgroundColor: surface,
  );
  return base.copyWith(
    textTheme: GoogleFonts.notoSansThaiTextTheme(base.textTheme).apply(bodyColor: const Color(0xFF161616), displayColor: const Color(0xFF161616)),
    appBarTheme: AppBarTheme(
      backgroundColor: surface, elevation: 0, scrolledUnderElevation: 0, foregroundColor: brandInk, centerTitle: false,
      titleTextStyle: GoogleFonts.notoSansThai(fontSize: 20, fontWeight: FontWeight.w700, color: brandInk),
    ),
    cardTheme: CardThemeData(
      color: Colors.white, elevation: 0, margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: const BorderSide(color: lineColor)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true, fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: lineColor)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: lineColor)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: brandInk, width: 1.5)),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: brandYellow, foregroundColor: brandInk, minimumSize: const Size.fromHeight(50),
        textStyle: GoogleFonts.notoSansThai(fontWeight: FontWeight.w700, fontSize: 15),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
      ),
    ),
    tabBarTheme: const TabBarThemeData(labelColor: brandInk, indicatorColor: brandYellow, dividerColor: lineColor),
  );
}
