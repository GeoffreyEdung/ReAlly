import 'package:flutter/material.dart';

bool isInValid(TextEditingController controller) {
  return controller.text.trim().isEmpty;
}

bool isValidEmail(String email) {
  return RegExp(
          r"^[a-zA-Z0-9.a-zA-Z0-9.!#$%&'*+-/=?^_`{|}~]+@[a-zA-Z0-9-]+\.[a-zA-Z]+")
      .hasMatch(email);
}

bool isValidPhone(String phone) {
  // Basic validation for international format or 10 digits
  return RegExp(r"^\+?[0-9]{10,15}$")
      .hasMatch(phone.replaceAll(RegExp(r'[\s-]'), ''));
}

bool isValidZip(String zip) {
  return RegExp(r"^\d{5}(-\d{4})?$").hasMatch(zip);
}
