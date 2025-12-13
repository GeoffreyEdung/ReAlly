import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:provider/provider.dart';
import 'package:really/screens/broker/others/home/profile_preview.dart';
import 'package:really/screens/broker/others/home/schedule_service.dart';
import 'package:really/utils/app_provider.dart';
import 'package:really/utils/functions.dart';
import 'package:really/utils/images.dart';
import 'package:really/utils/really_colors.dart';

class SelectAllyScreen extends StatefulWidget {
  String freelancerType;

  SelectAllyScreen({required this.freelancerType, super.key});

  @override
  State<SelectAllyScreen> createState() => _SelectAllyScreenState();
}

class _SelectAllyScreenState extends State<SelectAllyScreen> {
  FirebaseFirestore firestore = FirebaseFirestore.instance;

  List<Map<String, dynamic>> allys = [];

  @override
  void initState() {
    super.initState();
    fetchAlly();
  }

  void fetchAlly() async {
    EasyLoading.show();
    final query = await firestore
        .collection("users")
        .where("userType", isEqualTo: widget.freelancerType)
        .get();

    for (var element in query.docs) {
      var parsedUserInfo = element.data();
      allys.add(
        {
          "id": element.id,
          "name": parsedUserInfo["fullName"] ?? "",
          "status": parsedUserInfo["status"] ?? "Active",
          "price": parsedUserInfo["servicePrice"] ?? "0",
          "image": Images.photographer3,
          "about": parsedUserInfo["about"] ?? "",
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
              "Select Ally",
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 30),
            Flexible(
              child: ListView.separated(
                itemCount: allys.length,
                separatorBuilder: (_, __) => const SizedBox(height: 20),
                itemBuilder: (context, index) {
                  final ally = allys[index];
                  return Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 15, vertical: 15),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // TAP LEFT TO SCHEDULE
                        Expanded(
                          child: GestureDetector(
                            onTap: () {
                              context.read<AppProvider>().freelancerType =
                                  widget.freelancerType;
                              context.read<AppProvider>().freelancerId =
                                  ally["id"];
                              openNewScreen(
                                  context, const ScheduleServiceScreen());
                            },
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(50),
                                  child: Image.asset(
                                    ally["image"]!,
                                    width: 70,
                                    height: 70,
                                    fit: BoxFit.cover,
                                  ),
                                ),
                                const SizedBox(width: 15),

                                // THIS COLUMN *EXPANDS* TO AVOID OVERFLOW
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        ally["name"]!,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 14,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        "Status: ${ally["status"]}",
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: ReallyColors.semiTransparent2,
                                        ),
                                      ),
                                      Text(
                                        "Fee: ${ally["price"]}",
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: ReallyColors.semiTransparent2,
                                        ),
                                      ),

                                      // ✅ About now wraps cleanly
                                      Text(
                                        "About: ${ally["about"]}",
                                        maxLines: 3,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: ReallyColors.semiTransparent2,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),

                        const SizedBox(width: 10),

                        // VIEW PROFILE BUTTON (KEEP SMALL)
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: ReallyColors.deepBlue,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 4),
                            textStyle: const TextStyle(
                                fontSize: 12, fontWeight: FontWeight.bold),
                          ),
                          onPressed: () {
                            openNewScreen(context,
                                ProfilePreviewScreen(freelancerId: ally["id"]));
                          },
                          child: const Text(
                            "View",
                            style: TextStyle(color: ReallyColors.lightGray),
                          ),
                        ),
                      ],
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
