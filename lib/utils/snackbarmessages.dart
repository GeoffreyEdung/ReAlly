import 'package:flutter/material.dart';

void showLoading(BuildContext context, String title) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content:  Text(title),
      duration: const Duration(seconds: 2),
    ));
}

void showError(BuildContext context, String title) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(title),
          duration: const Duration(seconds: 2),
          backgroundColor: Colors.red,
        ));
}

void showSuccess(BuildContext context, String title) {
   ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                  content: Text(title),
                  duration: const Duration(seconds: 2),
                  backgroundColor: Colors.green,
                ));
}