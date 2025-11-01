import 'package:flutter/material.dart';
import 'package:really/utils/really_colors.dart';
import 'package:really/utils/images.dart';

class JobDetailsScreen extends StatefulWidget {
  const JobDetailsScreen({super.key});

  @override
  State<JobDetailsScreen> createState() => _JobDetailsScreenState();
}

class _JobDetailsScreenState extends State<JobDetailsScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text(
          "Jobs details",
          style: TextStyle(fontSize: 18),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 50),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Job Info Card
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 20),
              decoration: BoxDecoration(
                border: Border.all(color: ReallyColors.lightGray2),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Drone Photography",
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  SizedBox(height: 5),
                  Text(
                    "128 Main St",
                    style: TextStyle(color: ReallyColors.semiTransparent2),
                  ),
                  SizedBox(height: 2),
                  Text(
                    "April 30, 2025 at 1:00 PM",
                    style: TextStyle(color: ReallyColors.semiTransparent2),
                  ),
                  SizedBox(height: 2),
                  Text(
                    "Twilight Shots",
                    style: TextStyle(color: ReallyColors.semiTransparent2),
                  ),
                  SizedBox(height: 2),
                  Text(
                    "Status: Awaiting approval",
                    style: TextStyle(color: ReallyColors.semiTransparent2),
                  ),
                  SizedBox(height: 2),
                  Text(
                    "Offer: \$200",
                    style: TextStyle(color: ReallyColors.semiTransparent2),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Agent
            const Text("Agent",
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 8),
            _buildUserCard(
                "John Ben", Images.photographer1, "Ongoing Job: Yes"),

            const SizedBox(height: 30),

            // Photographer
            const Text("Photographer",
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 8),
            _buildUserCard(
                "james Ben", Images.photographer2, "Ongoing Job: Yes",
                height: 100),

            const SizedBox(height: 40),

            // Notes
            const Text("Notes",
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 6),
            const Text(
              "Capture the back and front of the building.",
              style: TextStyle(color: ReallyColors.semiTransparent2),
            ),

            const SizedBox(height: 50),

            // Images
            const Text("Images",
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 10),
            SizedBox(
              height: 80,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  _buildImage(Images.house),
                  _buildImage(Images.house),
                  _buildImage(Images.house),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildUserCard(String name, String imagePath, String subtitle,
      {double height = 80}) {
    return Container(
      height: height,
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        border: Border.all(color: ReallyColors.lightGray2),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 25,
                child: Image.asset(
                  imagePath,
                ),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name,
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(
                        fontSize: 12, color: ReallyColors.semiTransparent2),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildImage(String path) {
    return InkWell(
      // onTap: () => openNewScreen(
      //                     context,
      //                     ImagePreviewScreen(imagePath: Images.house),
      child: Container(
        margin: const EdgeInsets.only(right: 10),
        width: 80,
        height: 80,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          image: DecorationImage(image: AssetImage(path), fit: BoxFit.cover),
        ),
      ),
    );
  }
}
