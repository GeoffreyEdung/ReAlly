import 'package:flutter/material.dart';
import 'package:really/components/primary/function_button.dart';
import 'package:really/screens/agents/others/home/select_freelancer.dart';
import 'package:really/utils/functions.dart';
import 'package:really/utils/images.dart';
import 'package:really/utils/really_colors.dart';

class ChooseServiceScreen extends StatefulWidget {
  const ChooseServiceScreen({super.key});

  @override
  State<ChooseServiceScreen> createState() => _ChooseServiceScreenState();
}

class _ChooseServiceScreenState extends State<ChooseServiceScreen> {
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
                "Choose a service",
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),
              const Text(
                "Select a service you want",
                style: TextStyle(
                  fontSize: 14,
                  color: ReallyColors.semiTransparent2,
                ),
              ),
              const SizedBox(height: 50),
              FunctionButton(
                icon: Images.plus,
                label: "Installer",
                onPressed: () {
                  openNewScreen(
                      context,
                      SelectFreelancerScreen(
                        freelancerType: "Installer",
                      ));
                },
              ),
              const SizedBox(height: 10),
              FunctionButton(
                icon: Images.plus,
                label: "Photography",
                onPressed: () {
                  openNewScreen(context,
                      SelectFreelancerScreen(freelancerType: "Photographer"));
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
