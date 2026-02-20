import 'package:flutter/material.dart';

class ReallyColors {
  // New Orange / Slate Color Scheme
  static const Color primaryOrange = Color(0xFFF97316); // Main Accent
  static const Color darkOrange = Color(0xFFEA580C);
  static const Color slateDark =
      Color(0xFF0F172A); // Primary Background or Text
  static const Color slateMedium = Color(0xFF1E293B);
  static const Color slateSoft = Color(0xFF94A3B8); // Soft secondary text
  static const Color slateLightest = Color(0xFFF1F5F9); // Light backgrounds
  static const Color yellowAccent = Color(0xFFFCD34D); // Pop color

  // Legacy variables mapped to new palette to prevent instant build breaks
  static const Color deepBlue = primaryOrange;
  static const Color deepBlue2 = darkOrange;
  static const Color lightPurple = slateDark;
  static const Color softBlueGrey = slateSoft;
  static const Color softBlueGrey2 = slateLightest;
  static const Color lightGray = Color(0xFFE7E7E7);
  static const Color lightGray2 = Color(0xFFE1E1E1);
  static const Color lightGray3 = Color(0xFFF1F1F1);
  static const Color lightGray4 = Color(0xF8F8F8F8);
  static const Color semiTransparent = Color(0xFFC2C4CF);
  static const Color semiTransparent2 = Color(0xFF8C8B90);
}
