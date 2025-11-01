import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:really/components/primary/function_button.dart';
import 'package:really/components/secondary/for-broker/item_card.dart';
import 'package:really/components/secondary/for-broker/select-ally-job.dart';
import 'package:really/components/secondary/for-broker/select_sign_job.dart';
import 'package:really/screens/broker/others/home/add_property.dart';
import 'package:really/screens/broker/others/home/choose_service.dart';
import 'package:really/screens/broker/others/home/notification.dart';
import 'package:really/utils/app_provider.dart';
import 'package:really/utils/functions.dart';
import 'package:really/utils/images.dart';
import 'package:really/utils/really_colors.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 50),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Welcome 👋",
                        style: TextStyle(fontSize: 12),
                      ),
                      SizedBox(height: 4),
                      Text(
                        context.read<AppProvider>().userName,
                        style: TextStyle(
                          fontSize: 14,
                          color: ReallyColors.lightPurple,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  InkWell(
                    onTap: () {
                      openNewScreen(context, NotificationScreen());
                    },
                    child: const CircleAvatar(
                      backgroundColor: ReallyColors.lightGray3,
                      radius: 20,
                      child: Icon(Icons.notifications_none,
                          color: ReallyColors.semiTransparent2),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 50),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _buildStatBox("Ongoing jobs", "3"),
                  SizedBox(width: 10),
                  _buildStatBox("Total Spending", "\$2,222"),
                ],
              ),
              const SizedBox(height: 60),
              FunctionButton(
                icon: Images.plus,
                label: "Add and remove sign only",
                onPressed: () {
                  showDialog(
                    context: context,
                    builder: (context) => SelectSignJobDialog(),
                  );
                },
              ),
              FunctionButton(
                icon: Images.plus,
                label: "Start Here an book an Ally",
                onPressed: () {
                  showDialog(
                    context: context,
                    builder: (context) => SelectAllyJobDialog(),
                  );
                },
              ),
              const SizedBox(height: 20),
              Text(
                "Recently viewed",
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                height: 400,
                child: ListView.builder(
                  itemCount: 4,
                  itemBuilder: (context, index) {
                    return AgentItemCard();
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatBox(String label, String value) {
    return Expanded(
      child: Container(
        height: 110,
        width: MediaQuery.of(context).size.width / 3,
        margin: const EdgeInsets.symmetric(horizontal: 4),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: ReallyColors.softBlueGrey2,
          borderRadius: BorderRadius.circular(4),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              value,
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
