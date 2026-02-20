// photographer_card.dart

import 'package:flutter/material.dart';
import 'package:really/utils/really_colors.dart';

class BookingsItemCard extends StatelessWidget {
  final String name;
  final String status;
  final String fee;
  final String tags;
  final String imagePath;
  final VoidCallback? onTap;
  final Color? statusColor;

  const BookingsItemCard({
    super.key,
    required this.name,
    required this.status,
    required this.fee,
    required this.tags,
    required this.imagePath,
    this.onTap,
    this.statusColor,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        margin: EdgeInsets.only(bottom: 20),
        padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 15),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            // Avatar
            ClipRRect(
              borderRadius: BorderRadius.circular(50),
              child: Image.asset(
                imagePath,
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
                    name,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Text(
                        "Status: ",
                        style: const TextStyle(
                          fontSize: 12,
                          color: ReallyColors.semiTransparent2,
                        ),
                      ),
                      Text(
                        status,
                        style: TextStyle(
                          fontSize: 12,
                          color: statusColor,
                        ),
                      ),
                    ],
                  ),
                  Text(
                    "Fee: $fee",
                    style: const TextStyle(
                      fontSize: 12,
                      color: ReallyColors.semiTransparent2,
                    ),
                  ),
                  Text(
                    "Tag: $tags",
                    style: const TextStyle(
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
    );
  }
}
