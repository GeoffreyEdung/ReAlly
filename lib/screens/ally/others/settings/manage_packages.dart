import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:really/components/primary/action_button.dart';
import 'package:really/components/primary/input_field.dart';
import 'package:really/utils/really_colors.dart';
import 'package:really/utils/pricing_calculator.dart';
import 'package:really/utils/sanitizer.dart';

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
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 32),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.inventory_2_outlined,
                                  size: 64,
                                  color: Theme.of(context).colorScheme.outline,
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  "No packages added yet.",
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                    color: Theme.of(context).colorScheme.onSurface,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  "Create custom service packages with names, pricing, and deliverables for Brokers to book.",
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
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
                    onPressed: () => _showPackageDialog(),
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
    final String name = (package['name'] ?? package['title'] ?? package['category'] ?? "Package").toString();
    final String category = (package['category'] ?? "").toString();
    final String description = (package['description'] ?? "").toString();
    final double price = double.tryParse(package['price']?.toString() ?? "0") ?? 0.0;
    final bool includesSignFee = package['includesSignFee'] == true ||
        PricingCalculator.requiresSignFee(category) ||
        PricingCalculator.requiresSignFee(name);

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                    ),
                    if (category.isNotEmpty && category != name)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: Theme.of(context).colorScheme.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            category,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: Theme.of(context).colorScheme.primary,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    icon: const Icon(Icons.edit_outlined, size: 20),
                    color: Theme.of(context).colorScheme.primary,
                    tooltip: "Edit Package",
                    onPressed: () => _showPackageDialog(
                      initialPackage: package,
                      editIndex: index,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete_outline, size: 20, color: Colors.red),
                    tooltip: "Delete Package",
                    onPressed: () => _confirmDeletePackage(index, name),
                  ),
                ],
              ),
            ],
          ),
          if (description.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              description,
              style: TextStyle(
                fontSize: 13,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                height: 1.35,
              ),
            ),
          ],
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                "\$${price.toStringAsFixed(2)}",
                style: const TextStyle(
                  color: ReallyColors.primaryOrange,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              if (includesSignFee)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: ReallyColors.primaryOrange.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: ReallyColors.primaryOrange.withValues(alpha: 0.3),
                    ),
                  ),
                  child: const Text(
                    "Includes \$49 Sign Service",
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: ReallyColors.primaryOrange,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  void _showPackageDialog({Map<String, dynamic>? initialPackage, int? editIndex}) {
    final bool isEditing = initialPackage != null && editIndex != null;

    final String initialName = (initialPackage?['name'] ??
            initialPackage?['title'] ??
            initialPackage?['category'] ??
            "")
        .toString();
    final String initialCategory = (initialPackage?['category'] ?? "").toString();
    final String initialDescription =
        (initialPackage?['description'] ?? "").toString();

    // Determine initial base price (revert sign fee if previously included)
    final double rawPrice =
        double.tryParse(initialPackage?['price']?.toString() ?? "") ?? 0.0;
    bool initialIncludesSign = initialPackage?['includesSignFee'] == true ||
        PricingCalculator.requiresSignFee(initialCategory) ||
        PricingCalculator.requiresSignFee(initialName);

    double displayBasePrice = rawPrice;
    if (isEditing && initialIncludesSign && rawPrice >= PricingCalculator.signServiceCharge) {
      // If package stored basePrice explicitly, prefer it
      if (initialPackage['basePrice'] != null) {
        displayBasePrice = double.tryParse(initialPackage['basePrice'].toString()) ?? rawPrice;
      } else {
        displayBasePrice = rawPrice - PricingCalculator.signServiceCharge;
      }
    }

    final TextEditingController nameController =
        TextEditingController(text: initialName);
    final TextEditingController categoryController =
        TextEditingController(text: initialCategory);
    final TextEditingController priceController = TextEditingController(
      text: isEditing && displayBasePrice > 0
          ? (displayBasePrice % 1 == 0
              ? displayBasePrice.toInt().toString()
              : displayBasePrice.toStringAsFixed(2))
          : "",
    );
    final TextEditingController descriptionController =
        TextEditingController(text: initialDescription);

    bool includesSignFee = initialIncludesSign;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final double enteredBase =
                double.tryParse(priceController.text.trim()) ?? 0.0;
            final double calculatedTotal =
                enteredBase + (includesSignFee ? PricingCalculator.signServiceCharge : 0.0);

            return Dialog(
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20)),
              insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
              child: Container(
                constraints: const BoxConstraints(maxWidth: 500),
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surface,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            isEditing ? "Edit Package" : "Add New Package",
                            style: const TextStyle(
                                fontSize: 18, fontWeight: FontWeight.bold),
                          ),
                          IconButton(
                            icon: const Icon(Icons.close, size: 20),
                            onPressed: () => Navigator.pop(dialogContext),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      InputField(
                        hintText: "e.g. Platinum Listing Kit, MLS Shoot",
                        controller: nameController,
                        fieldName: "Package Name",
                      ),
                      const SizedBox(height: 12),
                      InputField(
                        hintText: "e.g. MLS Photos, Drone & Video, Floor Plans",
                        controller: categoryController,
                        fieldName: "Category",
                      ),
                      const SizedBox(height: 12),
                      InputField(
                        hintText: "0.00",
                        controller: priceController,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        fieldName: "Your Service Price (\$)",
                      ),
                      const SizedBox(height: 12),
                      InputField(
                        hintText: "List what's included (e.g. 25 HDR photos, 2D floor plan, 24h delivery)",
                        controller: descriptionController,
                        maxLines: 3,
                        fieldName: "Description & Details",
                      ),
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: includesSignFee
                                ? ReallyColors.primaryOrange
                                : Theme.of(context).colorScheme.outlineVariant,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        "Includes Sign Placement & Pickup",
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 13,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        "Adds \$${PricingCalculator.signServiceCharge.toStringAsFixed(0)} sign fee for the Sign Wrangler",
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: Theme.of(context)
                                              .colorScheme
                                              .onSurfaceVariant,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Switch(
                                  value: includesSignFee,
                                  activeThumbColor: ReallyColors.primaryOrange,
                                  onChanged: (val) {
                                    setDialogState(() {
                                      includesSignFee = val;
                                    });
                                  },
                                ),
                              ],
                            ),
                            const Divider(height: 16),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  "Broker Total Price:",
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onSurfaceVariant,
                                  ),
                                ),
                                Text(
                                  "\$${calculatedTotal.toStringAsFixed(2)}",
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                    color: ReallyColors.primaryOrange,
                                  ),
                                ),
                              ],
                            ),
                            if (includesSignFee)
                              Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Text(
                                  "(\$${enteredBase.toStringAsFixed(2)} to you + \$${PricingCalculator.signServiceCharge.toStringAsFixed(0)} to Sign Wrangler)",
                                  style: TextStyle(
                                    fontSize: 10,
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onSurfaceVariant,
                                    fontStyle: FontStyle.italic,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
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
                              onPressed: () => _saveOrUpdatePackage(
                                dialogContext: dialogContext,
                                name: nameController.text.trim(),
                                category: categoryController.text.trim(),
                                priceText: priceController.text.trim(),
                                description: descriptionController.text.trim(),
                                includesSignFee: includesSignFee,
                                editIndex: editIndex,
                              ),
                              child: Text(
                                isEditing ? "Save Changes" : "Add Package",
                                style: const TextStyle(fontWeight: FontWeight.bold),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _saveOrUpdatePackage({
    required BuildContext dialogContext,
    required String name,
    required String category,
    required String priceText,
    required String description,
    required bool includesSignFee,
    int? editIndex,
  }) async {
    final String finalName = name.isNotEmpty
        ? name
        : (category.isNotEmpty ? category : "Package");
    final String finalCategory = category.isNotEmpty
        ? category
        : finalName;

    if (finalName.isEmpty || priceText.isEmpty) {
      EasyLoading.showError("Please enter package name and price");
      return;
    }

    final double? basePrice = double.tryParse(priceText);
    if (basePrice == null || basePrice < 0) {
      EasyLoading.showError("Invalid price entered");
      return;
    }

    final double finalPrice =
        basePrice + (includesSignFee ? PricingCalculator.signServiceCharge : 0.0);

    final Map<String, dynamic> newPackage = Sanitizer.sanitizeMap({
      'name': finalName,
      'title': finalName,
      'category': finalCategory,
      'price': finalPrice,
      'basePrice': basePrice,
      'description': description,
      'includesSignFee': includesSignFee,
      'updatedAt': Timestamp.now(),
    });

    EasyLoading.show(status: editIndex != null ? "Updating..." : "Saving...");
    try {
      final doc = await _firestore.collection('users').doc(_uid).get();
      final List<dynamic> currentPackages =
          List.from(doc.data()?['packages'] ?? []);

      if (editIndex != null &&
          editIndex >= 0 &&
          editIndex < currentPackages.length) {
        currentPackages[editIndex] = newPackage;
      } else {
        currentPackages.add(newPackage);
      }

      await _firestore.collection('users').doc(_uid).update({
        'packages': currentPackages,
      });

      EasyLoading.showSuccess(
          editIndex != null ? "Package updated" : "Package added");
      if (!dialogContext.mounted) return;
      Navigator.pop(dialogContext);
    } catch (e) {
      EasyLoading.showError("Failed to save package");
    }
  }

  Future<void> _confirmDeletePackage(int index, String packageName) async {
    final bool? confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Delete Package"),
        content: Text("Are you sure you want to delete '$packageName'?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text("Delete", style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    EasyLoading.show(status: "Deleting...");
    try {
      final doc = await _firestore.collection('users').doc(_uid).get();
      final List<dynamic> packages = List.from(doc.data()?['packages'] ?? []);
      if (index >= 0 && index < packages.length) {
        packages.removeAt(index);
        await _firestore.collection('users').doc(_uid).update({
          'packages': packages,
        });
        EasyLoading.showSuccess("Package deleted");
      }
    } catch (e) {
      EasyLoading.showError("Failed to delete package");
    }
  }
}
