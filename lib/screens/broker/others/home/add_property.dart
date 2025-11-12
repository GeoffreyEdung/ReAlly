import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:provider/provider.dart';
import 'package:really/components/primary/action_button.dart';
import 'package:really/components/primary/input_field2.dart';
import 'package:really/screens/broker/others/home/select_ally.dart';
import 'package:really/utils/app_provider.dart';
import 'package:really/utils/functions.dart';
import 'package:really/utils/really_colors.dart';
import 'package:really/utils/text_validator.dart';

class AddPropertyScreen extends StatefulWidget {
  const AddPropertyScreen({super.key});

  @override
  State<AddPropertyScreen> createState() => _AddPropertyScreenState();
}

class _AddPropertyScreenState extends State<AddPropertyScreen> {
  FirebaseFirestore firestore = FirebaseFirestore.instance;

  TextEditingController addressController = TextEditingController();
  TextEditingController squareFootageController = TextEditingController();
  TextEditingController descriptionController = TextEditingController();

  String? selectedPropertyType;
  String? inventoryOption;

  final List<String> propertyTypes = [
    'House',
    'Apartment',
    'Condo',
    'Office',
  ];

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
                "Add new property",
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),
              const Text(
                "Fill in the details",
                style: TextStyle(
                  fontSize: 14,
                  color: ReallyColors.semiTransparent2,
                ),
              ),
              const SizedBox(height: 50),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  InputField2(
                    controller: addressController,
                    label: "Address",
                    maxLines: 2,
                    hintText: "Input your address",
                  ),
                  const SizedBox(height: 20),

                  // Property Type Dropdown
                  const Text(
                    "Property type",
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 5),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                          color: ReallyColors.softBlueGrey, width: 0.5),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: selectedPropertyType,
                        hint: const Text(
                          "Select property type",
                          style: TextStyle(
                              fontSize: 14,
                              color: ReallyColors.semiTransparent2),
                        ),
                        isExpanded: true,
                        icon: const Icon(Icons.keyboard_arrow_down),
                        onChanged: (value) {
                          setState(() {
                            selectedPropertyType = value;
                          });
                        },
                        items: propertyTypes.map((type) {
                          return DropdownMenuItem(
                            value: type,
                            child: Text(type),
                          );
                        }).toList(),
                      ),
                    ),
                  ),
                  const SizedBox(height: 30),
                  InputField2(
                    controller: squareFootageController,
                    label: "Square Footage",
                  ),
                  const SizedBox(height: 30),
                  InputField2(
                    controller: descriptionController,
                    label: "Description",
                    maxLines: 2,
                  ),
                ],
              ),
              const SizedBox(height: 50),
              ActionButton(
                title: "Continue",
                onPressed: () {
                  addProperty();
                },
              )
            ],
          ),
        ),
      ),
    );
  }

  void addProperty() {
    if (isInValid(addressController) ||
        selectedPropertyType == null ||
        isInValid(squareFootageController) ||
        isInValid(descriptionController)) {
      EasyLoading.showError("Please complete all fields");
      return;
    }

    final provider = context.read<AppProvider>();

    provider.propertyAddress = addressController.text.trim();
    provider.propertyType = selectedPropertyType!;
    provider.propertySquareFootage = squareFootageController.text.trim();
    provider.propertyDescription = descriptionController.text.trim();

    openNewScreen(
      context,
      SelectAllyScreen(freelancerType: "ally"),
    );
  }
}
