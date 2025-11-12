import 'package:flutter/material.dart';
import 'package:really/components/primary/function_button.dart';
import 'package:really/components/secondary/for-freelancer/item_card.dart';
import 'package:really/utils/functions.dart';
import 'package:really/utils/images.dart';
import 'package:really/utils/really_colors.dart';

class InventoryScreen extends StatefulWidget {
  const InventoryScreen({super.key});

  @override
  State<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends State<InventoryScreen> {
  String selectedStatus = 'In';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          "Inventory",
          style: TextStyle(fontSize: 18),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 50),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FunctionButton(
                  label: "Scan QR code", icon: Images.plus, onPressed: () {}),
              const SizedBox(height: 40),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _buildFilterButton("In", () {
                    setState(() => selectedStatus = "In");
                  }),
                  const SizedBox(width: 20),
                  _buildFilterButton("Out", () {
                    setState(() => selectedStatus = "Out");
                  }),
                ],
              ),
              const SizedBox(height: 20),
              SizedBox(
                height: 400,
                child: ListView.builder(
                  itemCount: 3,
                  itemBuilder: (context, index) {
                    return FreelancerItemCard(
                      onTap: () {},
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFilterButton(String label, VoidCallback onTap) {
    final bool isSelected = selectedStatus == label;

    return InkWell(
      borderRadius: BorderRadius.circular(6),
      onTap: onTap,
      child: Container(
        height: 45,
        width: 130,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: Colors.transparent,
          border: Border.all(
            color: isSelected
                ? ReallyColors.deepBlue
                : ReallyColors.semiTransparent2,
            width: 1,
          ),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 12,
            color: isSelected ? ReallyColors.deepBlue : Colors.black,
          ),
        ),
      ),
    );
  }
}
