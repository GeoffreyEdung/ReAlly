import 'package:flutter/material.dart';
import 'package:really/components/primary/function_button.dart';
import 'package:really/screens/admin/scan_code.dart';
import 'package:really/utils/functions.dart';
import 'package:really/utils/images.dart';
import 'package:really/utils/really_colors.dart';

class QrCodeScreen extends StatefulWidget {
  const QrCodeScreen({super.key});

  @override
  State<QrCodeScreen> createState() => _QrCodeScreenState();
}

class _QrCodeScreenState extends State<QrCodeScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 50),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "Qr code",
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),
              const Text(
                "Choose a date and time you want ur service",
                style: TextStyle(
                  fontSize: 14,
                  color: ReallyColors.semiTransparent2,
                ),
              ),
              const SizedBox(height: 50),
              FunctionButton(
                icon: Images.plus,
                label: "Scan Qr code",
                onPressed: () {
                  openNewScreen(context, ScanCodeScreen());
                },
              ),
              FunctionButton(
                icon: Images.plus,
                label: "Add Qr code",
                onPressed: () {},
              ),
            ],
          ),
        ),
      ),
    );
  }
}
