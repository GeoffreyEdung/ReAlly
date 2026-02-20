import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:really/components/primary/function_button.dart';
import 'package:really/components/secondary/for-freelancer/item_card.dart';
import 'package:really/screens/common/qr_scanner_screen.dart';
import 'package:really/utils/functions.dart';
import 'package:really/utils/images.dart';
import 'package:really/utils/inventory_service.dart';
import 'package:really/utils/really_colors.dart';

class InventoryScreen extends StatefulWidget {
  const InventoryScreen({super.key});

  @override
  State<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends State<InventoryScreen> {
  String selectedStatus = 'In';
  final InventoryService _inventoryService = InventoryService();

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
                label: "Scan QR code",
                icon: Images.plus,
                onPressed: () {
                  openNewScreen(
                    context,
                    QRScannerScreen(
                      onScan: (qrId) {
                        _showScanOptions(qrId);
                      },
                    ),
                  );
                },
              ),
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
              StreamBuilder<QuerySnapshot>(
                stream: _inventoryService.getInventoryStream(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  final docs = snapshot.data?.docs ?? [];
                  final filteredDocs = docs.where((doc) {
                    final data = doc.data() as Map<String, dynamic>;
                    return data['status'] == selectedStatus;
                  }).toList();

                  if (filteredDocs.isEmpty) {
                    return SizedBox(
                      height: 200,
                      child: Center(
                        child: Text(
                          "No items currently '$selectedStatus'",
                          style: const TextStyle(color: Colors.grey),
                        ),
                      ),
                    );
                  }

                  return ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: filteredDocs.length,
                    itemBuilder: (context, index) {
                      final data =
                          filteredDocs[index].data() as Map<String, dynamic>;
                      return FreelancerItemCard(
                        status: data['status'],
                        address: "${data['type']}: ${data['id']}",
                        type: data['status'] == 'Out'
                            ? "At: ${data['address'] ?? 'Unknown'}"
                            : "Ready for assignment",
                        date: (data['lastUpdated'] as Timestamp?)
                                ?.toDate()
                                .toString()
                                .split('.')[0] ??
                            "Just now",
                        onTap: () {
                          _showScanOptions(data['id']);
                        },
                      );
                    },
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showScanOptions(String qrId) {
    showModalBottomSheet(
      context: context,
      builder: (context) {
        return SafeArea(
          child: Wrap(
            children: [
              ListTile(
                leading: const Icon(Icons.login, color: Colors.green),
                title: Text("Check In (Set to 'In')"),
                onTap: () {
                  Navigator.pop(context);
                  _inventoryService.checkInItem(qrId);
                },
              ),
              ListTile(
                leading: const Icon(Icons.logout, color: Colors.red),
                title: Text("Check Out (Set to 'Out')"),
                onTap: () {
                  Navigator.pop(context);
                  _inventoryService.checkOutItem(qrId,
                      address: "Manual Payout/Pickup");
                },
              ),
            ],
          ),
        );
      },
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
            color: isSelected
                ? ReallyColors.deepBlue
                : Theme.of(context).colorScheme.onSurface,
          ),
        ),
      ),
    );
  }
}
