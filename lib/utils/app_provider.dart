import 'package:flutter/material.dart';
import 'package:really/components/constants/user_type.dart';

class AppProvider extends ChangeNotifier {
  UserType userType = UserType.none;
  String userName = "";

  Map<String, dynamic> bookingInfo = {};
  String freelancerType = "";
  String freelancerId = "";
  String propertyId = "";
  DateTime? serviceDate;
  TimeOfDay? serviceTime;
  String serviceAddress = "";
  String serviceTitle = "";
  String serviceDescription = "";
  double servicePrice = 0;

  void setUserType(UserType type) {
    userType = type;
    notifyListeners();
  }

  void setUserName(String name) {
    userName = name;
    notifyListeners();
  }

  void clearBookingInfo() {
    freelancerType = "";
    freelancerId = "";
    propertyId = "";
    serviceDate = null;
    serviceTime = null;
    serviceAddress = "";
    serviceTitle = "";
    serviceDescription = "";
    servicePrice = 0;
  }
}
