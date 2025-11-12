import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:really/components/primary/profile_image.dart';
import 'package:really/screens/broker/others/home/schedule_service.dart';
import 'package:really/utils/really_colors.dart';

class ProfilePreviewScreen extends StatelessWidget {
  final String allyId; // broker passes the freelancer ID

  const ProfilePreviewScreen({super.key, required this.allyId});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: FirebaseFirestore.instance.collection("users").doc(allyId).get(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final data = snapshot.data!.data()!;
        final fullName = data["fullName"] ?? "";
        final about = data["about"] ?? "";
        final price = data["servicePrice"] ?? "";
        final tags = List<String>.from(data["serviceTags"] ?? []);
        final photoURL = data["photoURL"];

        return Scaffold(
          backgroundColor: Colors.white,
          appBar: AppBar(
            title:
                const Text("Profile Preview", style: TextStyle(fontSize: 18)),
            backgroundColor: Colors.white,
            elevation: 0,
            foregroundColor: Colors.black,
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 40),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                ProfileImage(photoURL: photoURL, size: 110),
                const SizedBox(height: 20),
                Text(fullName,
                    style: const TextStyle(
                        fontSize: 22, fontWeight: FontWeight.bold)),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 10,
                  children: tags
                      .map((tag) => Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: ReallyColors.softBlueGrey2,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(tag),
                          ))
                      .toList(),
                ),
                const SizedBox(height: 25),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text("Service Price: ",
                        style: TextStyle(
                            fontSize: 14, fontWeight: FontWeight.w500)),
                    Text("\$$price",
                        style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.black)),
                  ],
                ),
                const SizedBox(height: 35),
                Align(
                  alignment: Alignment.centerLeft,
                  child: const Text("About",
                      style:
                          TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
                ),
                const SizedBox(height: 10),
                Text(
                  about,
                  style: const TextStyle(
                      fontSize: 14, color: Colors.black87, height: 1.5),
                ),
                const SizedBox(height: 40),
              ],
            ),
          ),
        );
      },
    );
  }
}
