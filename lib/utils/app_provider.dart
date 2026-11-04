import 'package:flutter/material.dart';
import 'package:really/components/constants/user_type.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppProvider extends ChangeNotifier {
  static const String _themePrefKey = 'user_theme_mode';

  UserType userType = UserType.none;
  String userName = "";
  String bookingMode = "";
  ThemeMode themeMode = ThemeMode.dark;
  String? userZipCode;

  AppProvider() {
    _loadPreferences();
  }

  Future<void> _loadPreferences() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedTheme = prefs.getString(_themePrefKey);
      if (savedTheme != null) {
        if (savedTheme == 'light') {
          themeMode = ThemeMode.light;
        } else if (savedTheme == 'dark') {
          themeMode = ThemeMode.dark;
        } else {
          themeMode = ThemeMode.system;
        }
        notifyListeners();
      }
    } catch (_) {}
  }

  Map<String, dynamic> bookingInfo = {};
  String freelancerType = "";
  String freelancerId = "";
  String propertyId = "";
  DateTime? serviceDate;
  TimeOfDay? serviceTime;
  DateTime? signInstallDate;
  TimeOfDay? signInstallTime;
  String serviceAddress = "";
  String pickupAddress = "";
  String serviceTitle = "";
  String serviceDescription = "";
  double servicePrice = 0;
  String propertyAddress = "";
  String propertyType = "";
  String propertySquareFootage = "";
  String propertyDescription = "";
  bool jobPickedUp = false;
  bool signInstalled = false; // This tracks if it's already installed (status)
  bool needsSignService = false; // This tracks if the recruiter requested it
  bool isMyAlly = false;
  String bookingId = "";

  void setBookingId(String id) {
    bookingId = id;
    notifyListeners();
  }

  void toggleJobPickedUp(bool value) {
    jobPickedUp = value;
    notifyListeners();
  }

  void toggleSignInstalled(bool value) {
    signInstalled = value;
    notifyListeners();
  }

  void setUserType(UserType type) {
    if (userType == type) return;
    userType = type;
    notifyListeners();
  }

  void setBookingMode(String mode) {
    bookingMode = mode; // "property", "general", "sign"
    notifyListeners();
  }

  void setUserName(String name) {
    userName = name;
    notifyListeners();
  }

  void setThemeMode(ThemeMode mode) async {
    themeMode = mode;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_themePrefKey, mode.name);
    } catch (_) {}
  }

  void setUserZipCode(String? zip) {
    userZipCode = zip;
    notifyListeners();
  }

  void clearBookingInfo() {
    freelancerType = "";
    freelancerId = "";
    propertyId = "";
    propertyAddress = "";
    propertyType = "";
    propertySquareFootage = "";
    propertyDescription = "";
    serviceDate = null;
    serviceTime = null;
    signInstallDate = null;
    signInstallTime = null;
    serviceAddress = "";
    pickupAddress = "";
    serviceTitle = "";
    serviceDescription = "";
    servicePrice = 0;
    bookingId = "";
    isMyAlly = false;
    needsSignService = false;
    notifyListeners();
  }
}
