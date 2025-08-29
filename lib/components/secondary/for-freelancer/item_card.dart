import 'package:flutter/material.dart';
import 'package:really/utils/images.dart';
import 'package:really/utils/really_colors.dart';

class FreelancerItemCard extends StatelessWidget {
  final String? imagePath;
  final String? address;
  final String? type;
  final String? status;
  final String? date;
  final VoidCallback? onTap;

  const FreelancerItemCard({
    super.key,
    this.imagePath,
    this.address,
    this.type,
    this.status,
    this.date,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 15),
        padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: Image.asset(
                imagePath ?? Images.lockBox,
                width: 85,
                height: 90,
                fit: BoxFit.cover,
              ),
            ),
            const SizedBox(width: 20),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    address ?? "123 Elm St",
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 5),
                  Text("Type: ${type ?? 'photography'}", style: TextStyle(color: ReallyColors.semiTransparent2),),
                  Text("Status: ${status ?? 'pending'}", style: TextStyle(color: ReallyColors.semiTransparent2),),
                  Text("Pickup: ${date ?? 'Tue, Feb 5'}", style: TextStyle(color: ReallyColors.semiTransparent2),),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
