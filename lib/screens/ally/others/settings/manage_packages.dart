import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:really/components/primary/action_button.dart';
import 'package:really/components/primary/input_field.dart';
import 'package:really/utils/really_colors.dart';
import 'package:really/utils/pricing_calculator.dart';

class ManagePackagesScreen extends StatefulWidget {
  const ManagePackagesScreen({super.key});

  @override
  State<ManagePackagesScreen> createState() => _ManagePackagesScreenState();
}

class _ManagePackagesScreenState extends State<ManagePackagesScreen> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final String _uid = FirebaseAuth.instance.currentUser?.uid ?? "";

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Manage Packages", style: TextStyle(fontSize: 18)),
      ),
      body: SafeArea(
        child: StreamBuilder<DocumentSnapshot>(
          stream: _firestore.collection('users').doc(_uid).snapshots(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            final data = snapshot.data?.data() as Map<String, dynamic>? ?? {};
            final List<dynamic> packages = data['packages'] ?? [];

            return Column(
              children: [
                Expanded(
                  child: packages.isEmpty
                      ? const Center(
                          child: Text(
                            "No packages added yet.",
                            style: TextStyle(color: Colors.grey),
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.all(20),
                          itemCount: packages.length,
                          itemBuilder: (context, index) {
                            final package =
                                packages[index] as Map<String, dynamic>;
                            return _buildPackageCard(package, index);
                          },
                        ),
                ),
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: ActionButton(
                    title: "Add New Package",
                    onPressed: _showAddPackageDialog,
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildPackageCard(Map<String, dynamic> package, int index) {
    return Container(
      margin: const EdgeInsets.only(bottom: 15),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  package['category'] ?? "Unknown",
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  "\$${package['price']}",
                  style: const TextStyle(
                      color: ReallyColors.primaryOrange,
                      fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline, color: Colors.red),
            onPressed: () => _deletePackage(index),
          ),
        ],
      ),
    );
  }

  void _showAddPackageDialog() {
    final TextEditingController categoryController = TextEditingController();
    final TextEditingController priceController = TextEditingController();

    showDialog(
      context: context,
      builder: (dialogContext) {
        return Dialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  "Add Package",
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 20),
                InputField(
                  hintText: "Category (e.g. MLS Photos)",
                  controller: categoryController,
                  fieldName: "Package Category",
                ),
                const SizedBox(height: 10),
                InputField(
                  hintText: "Price",
                  controller: priceController,
                  keyboardType: TextInputType.number,
                  fieldName: "Package Price",
                ),
                const SizedBox(height: 10),
                const Text(
                  "Note: If your package category includes a Sign Service, a \$${49} sign service fee will automatically be added to the final price shown to Brokers.",
                  style: TextStyle(
                    fontSize: 11,
                    color: Colors.grey,
                    fontStyle: FontStyle.italic,
                  ),
                ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: TextButton(
                        onPressed: () => Navigator.pop(dialogContext),
                        child: const Text("Cancel"),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: ReallyColors.primaryOrange,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                        onPressed: () => _savePackage(
                            dialogContext, categoryController.text, priceController.text),
                        child: const Text("Add Package",
                            style: TextStyle(fontWeight: FontWeight.bold)),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _savePackage(BuildContext dialogContext, String category, String price) async {
    if (category.isEmpty || price.isEmpty) {
      EasyLoading.showError("Please fill all fields");
      return;
    }

    final double? basePrice = double.tryParse(price);
    if (basePrice == null) {
      EasyLoading.showError("Invalid price");
      return;
    }

    final bool hasSignFee = PricingCalculator.requiresSignFee(category);
    final double finalPrice = basePrice + (hasSignFee ? PricingCalculator.signServiceCharge : 0);

    EasyLoading.show(status: "Saving...");
    try {
      await _firestore.collection('users').doc(_uid).update({
        'packages': FieldValue.arrayUnion([
          {'category': category, 'price': finalPrice}
        ])
      });
      EasyLoading.showSuccess("Package added");
      if (!dialogContext.mounted) return;
      Navigator.pop(dialogContext);
    } catch (e) {
      EasyLoading.showError("Failed to save package");
    }
  }

  Future<void> _deletePackage(int index) async {
    EasyLoading.show(status: "Deleting...");
    try {
      final doc = await _firestore.collection('users').doc(_uid).get();
      final List<dynamic> packages = List.from(doc.data()?['packages'] ?? []);
      packages.removeAt(index);

      await _firestore
          .collection('users')
          .doc(_uid)
          .update({'packages': packages});
      EasyLoading.showSuccess("Package deleted");
    } catch (e) {
      EasyLoading.showError("Failed to delete package");
    }
  }
}
