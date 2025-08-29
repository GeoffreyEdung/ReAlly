import 'package:flutter/material.dart';

bool isInValid(TextEditingController controller) {
  if (controller.text == "") {
    return true;
  } else {
    return false;
  }
}
