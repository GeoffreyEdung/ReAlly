import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:provider/provider.dart';
import 'package:really/screens/agents/others/home/select_property.dart';
import 'package:really/utils/app_provider.dart';
import 'package:really/utils/functions.dart';
import 'package:really/utils/images.dart';
import 'package:really/utils/really_colors.dart';

class SelectFreelancerScreen extends StatefulWidget {
  String freelancerType;

  SelectFreelancerScreen({required this.freelancerType, super.key});

  @override
  State<SelectFreelancerScreen> createState() => _SelectFreelancerScreenState();
}

class _SelectFreelancerScreenState extends State<SelectFreelancerScreen> {
  FirebaseFirestore firestore = FirebaseFirestore.instance;

  List<Map<String, dynamic>> photographers = [];

  @override
  void initState() {
    super.initState();
    fetchFreelancers();
  }

  void fetchFreelancers() async {
    EasyLoading.show();
    final query = await firestore
        .collection("users")
        .where("serviceTags", arrayContains: widget.freelancerType)
        .get();

    for (var element in query.docs) {
      var parsedUserInfo = element.data() as Map<String, dynamic>;
      photographers.add(
        {
          "id": element.id,
          "name": parsedUserInfo["fullName"],
          "status": parsedUserInfo["status"],
          "price": parsedUserInfo["servicePrice"],
          "image": Images.photographer3,
          "about": parsedUserInfo["about"],
        },
      );
    }
    EasyLoading.dismiss();

    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ReallyColors.lightGray3,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 50),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "Select Freelancer",
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 30),
            Flexible(
              child: ListView.separated(
                itemCount: photographers.length,
                separatorBuilder: (_, __) => const SizedBox(height: 20),
                itemBuilder: (context, index) {
                  final photographer = photographers[index];
                  return InkWell(
                    onTap: () {
                      context.read<AppProvider>().freelancerType =
                          widget.freelancerType;
                      context.read<AppProvider>().freelancerId =
                          photographer["id"];
                      openNewScreen(context, SelectProperty());
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 20, vertical: 15),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.start,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          // Avatar
                          ClipRRect(
                            borderRadius: BorderRadius.circular(50),
                            child: Image.asset(
                              photographer["image"]!,
                              width: 100,
                              height: 100,
                              fit: BoxFit.cover,
                            ),
                          ),
                          const SizedBox(width: 30),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  photographer["name"]!,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  "Status: ${photographer["status"]}",
                                  style: TextStyle(
                                      fontSize: 12,
                                      color: ReallyColors.semiTransparent2),
                                ),
                                Text(
                                  "Fee: ${photographer["price"]}",
                                  style: TextStyle(
                                      fontSize: 12,
                                      color: ReallyColors.semiTransparent2),
                                ),
                                Text(
                                  "About: ${photographer["about"]}",
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                      fontSize: 12,
                                      color: ReallyColors.semiTransparent2),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
