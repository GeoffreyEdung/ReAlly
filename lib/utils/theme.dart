import 'package:flutter/material.dart';
import 'package:really/utils/really_colors.dart';

ThemeData lightMode = ThemeData(
    brightness: Brightness.light,
    colorScheme: const ColorScheme.light(
      surface: Colors.white,
      primary: ReallyColors.deepBlue,
      secondary: Color.fromARGB(255, 208, 229, 238),
      tertiary: Colors.black45,
    ));

ThemeData darkMode = ThemeData(
    brightness: Brightness.dark,
    colorScheme: const ColorScheme.dark(
      surface: Color.fromARGB(255, 35, 35, 35),
      primary: ReallyColors.deepBlue,
      secondary: Color.fromARGB(255, 170, 195, 205),
      tertiary: ReallyColors.lightGray3,
    ));
