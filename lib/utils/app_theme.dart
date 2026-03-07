import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:really/utils/really_colors.dart';

class AppTheme {
  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: Colors.white,
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        shadowColor: Colors.transparent,
        elevation: 0,
        iconTheme: IconThemeData(color: Colors.black),
        titleTextStyle: TextStyle(
            color: Colors.black, fontSize: 18, fontWeight: FontWeight.bold),
      ),
      colorScheme: const ColorScheme.light(
        primary: ReallyColors.primaryOrange,
        onPrimary: Colors.white,
        primaryContainer: ReallyColors.primaryOrange,
        onPrimaryContainer: Colors.white,
        secondary: ReallyColors.darkOrange,
        surface: Colors.white,
        onSurface: Colors.black,
        onSurfaceVariant: ReallyColors.semiTransparent2,
        surfaceContainerHighest:
            ReallyColors.lightGray3, // Replaces static light gray fills
      ),
      fontFamily: GoogleFonts.poppins().fontFamily,
      textTheme:
          GoogleFonts.poppinsTextTheme(ThemeData.light().textTheme).copyWith(
        bodyLarge: const TextStyle(color: Colors.black, fontSize: 14),
        bodyMedium: const TextStyle(color: Colors.black, fontSize: 12),
        titleLarge: const TextStyle(
            color: Colors.black, fontSize: 20, fontWeight: FontWeight.bold),
        titleMedium: const TextStyle(
            color: Colors.black, fontSize: 16, fontWeight: FontWeight.bold),
      ),
      iconTheme: const IconThemeData(color: Colors.black),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: ReallyColors.lightGray2,
        selectedItemColor: ReallyColors.primaryOrange,
        unselectedItemColor: Colors.black,
        elevation: 0,
        selectedLabelStyle: TextStyle(fontWeight: FontWeight.bold),
      ),
      cardTheme: CardThemeData(
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        color: Colors.white,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: ReallyColors.lightGray3,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide:
              const BorderSide(color: ReallyColors.primaryOrange, width: 1),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          padding: const EdgeInsets.symmetric(vertical: 16),
        ),
      ),
    );
  }

  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: ReallyColors.slateDark,
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        shadowColor: Colors.transparent,
        elevation: 0,
        iconTheme: IconThemeData(color: Colors.white),
        titleTextStyle: TextStyle(
            color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
      ),
      colorScheme: const ColorScheme.dark(
        primary: ReallyColors.primaryOrange,
        onPrimary: Colors.white,
        primaryContainer: ReallyColors.primaryOrange,
        onPrimaryContainer: Colors.white,
        secondary: ReallyColors.darkOrange,
        surface: ReallyColors.slateDark,
        onSurface: Colors.white,
        onSurfaceVariant: ReallyColors.slateSoft,
        surfaceContainerHighest: ReallyColors
            .slateMedium, // Replaces static light gray fills for dark mode
      ),
      fontFamily: GoogleFonts.poppins().fontFamily,
      textTheme:
          GoogleFonts.poppinsTextTheme(ThemeData.dark().textTheme).copyWith(
        bodyLarge: const TextStyle(color: Colors.white, fontSize: 14),
        bodyMedium: const TextStyle(color: Colors.white, fontSize: 12),
        titleLarge: const TextStyle(
            color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
        titleMedium: const TextStyle(
            color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
      ),
      iconTheme: const IconThemeData(color: Colors.white),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: ReallyColors.slateMedium,
        selectedItemColor: ReallyColors.primaryOrange,
        unselectedItemColor: Colors.white,
        elevation: 0,
        selectedLabelStyle: TextStyle(fontWeight: FontWeight.bold),
      ),
      cardTheme: CardThemeData(
        elevation: 4,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        color: ReallyColors.slateMedium,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: ReallyColors.slateMedium,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide:
              const BorderSide(color: ReallyColors.primaryOrange, width: 1),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          padding: const EdgeInsets.symmetric(vertical: 16),
        ),
      ),
    );
  }
}
