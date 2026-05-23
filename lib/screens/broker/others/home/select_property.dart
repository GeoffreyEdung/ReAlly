import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:provider/provider.dart';
import 'package:really/screens/broker/others/home/schedule_service.dart';
import 'package:really/utils/app_provider.dart';
import 'package:really/utils/functions.dart';
import 'package:really/utils/images.dart';
import 'package:really/components/layout/desktop_container.dart';

class SelectProperty extends StatefulWidget {
  const SelectProperty({super.key});

  @override
  State<SelectProperty> createState() => _SelectPropertyScreenState();
}

class _SelectPropertyScreenState extends State<SelectProperty> {
  List<Map<String, dynamic>> properties = [];

  FirebaseFirestore firestore = FirebaseFirestore.instance;

  final TextEditingController searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    fetchProperties();
  }

  void fetchProperties() async {
    EasyLoading.show();
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        final query = await firestore
            .collection("properties")
            .where("agentId", isEqualTo: user.uid)
            .get();

        List<Map<String, dynamic>> loadedProperties = [];
        for (var element in query.docs) {
          var parsePropertyInfo = element.data();
          loadedProperties.add(
            {
              "id": element.id,
              "address": parsePropertyInfo["address"] ?? "No Address",
              "description": parsePropertyInfo["description"] ?? "",
              "squareFootage": parsePropertyInfo["squareFootage"] ?? "",
              "image": Images.house,
            },
          );
        }
        setState(() {
          properties = loadedProperties;
        });
      }
    } catch (e) {
      EasyLoading.showError("Failed to fetch properties: $e");
    } finally {
      EasyLoading.dismiss();
    }
  }

  @override
  Widget build(BuildContext context) {
    return DesktopContainer(
      child: Scaffold(
        backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
        ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 50),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "Select property",
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 30),
            Expanded(
              child: ListView.builder(
                itemCount: properties.length,
                itemBuilder: (context, index) {
                  var property = properties[index];

                  return _buildPropertyTile(
                    address: property["address"],
                    description: property["description"],
                    squareFootage: property["squareFootage"],
                    onTap: () {
                      context.read<AppProvider>().propertyId = property["id"];
                      openNewScreen(context, ScheduleServiceScreen());
                    },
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

  Widget _buildPropertyTile({
    required String address,
    required String description,
    required String squareFootage,
    required VoidCallback onTap,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      margin: const EdgeInsets.symmetric(vertical: 5),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey.shade300),
        borderRadius: BorderRadius.circular(6),
      ),
      child: ListTile(
        leading: Image.asset(Images.house),
        title: Text(
          address,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 14,
          ),
        ),
        subtitle: Text("${squareFootage}sqft\n$description"),
        onTap: onTap,
      ),
    );
  }
}
