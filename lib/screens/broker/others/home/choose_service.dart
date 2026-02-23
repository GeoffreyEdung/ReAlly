import 'package:really/components/primary/function_button.dart';
import 'package:really/components/constants/service_categories.dart';
import 'package:really/screens/broker/others/home/select_ally.dart';
import 'package:really/utils/app_provider.dart';
import 'package:really/utils/functions.dart';
import 'package:really/utils/images.dart';
import 'package:really/utils/really_colors.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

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
              const SizedBox(height: 30),
              const Text(
                "Photography & Media",
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 15),
              ...ServiceCategories.standardCategories.map((category) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: FunctionButton(
                    icon: Images.plus,
                    label: category,
                    onPressed: () {
                      context.read<AppProvider>().setBookingMode("general");
                      context.read<AppProvider>().serviceTitle = category;
                      openNewScreen(
                          context,
                          const SelectAllyScreen(
                            freelancerType: "Photographer",
                          ));
                    },
                  ),
                );
              }).toList(),
              const SizedBox(height: 30),
              const Text(
                "Sign Services",
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 15),
              FunctionButton(
                icon: Images.plus,
                label: "Install Sign",
                onPressed: () {
                  context.read<AppProvider>().setBookingMode("sign");
                  context.read<AppProvider>().serviceTitle = "Install Sign";
                  openNewScreen(
                      context,
                      const SelectAllyScreen(
                        freelancerType: "Sign Wrangler",
                      ));
                },
              ),
              const SizedBox(height: 10),
              FunctionButton(
                icon: Images.plus,
                label: "Remove Sign",
                onPressed: () {
                  context.read<AppProvider>().setBookingMode("sign");
                  context.read<AppProvider>().serviceTitle = "Remove Sign";
                  openNewScreen(
                      context,
                      const SelectAllyScreen(
                        freelancerType: "Sign Wrangler",
                      ));
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
