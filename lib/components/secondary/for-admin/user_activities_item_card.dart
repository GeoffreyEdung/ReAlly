// photographer_card.dart

import 'package:flutter/material.dart';
import 'package:really/utils/really_colors.dart';

class UserActivitiesItemCard extends StatelessWidget {
  final String name;
  final String jobsCompleted;
  final String totalEarned;
  final String ongoingJob;
  final String imagePath;
  final VoidCallback? onTap;
  final Color? statusColor;

  const UserActivitiesItemCard({
    super.key,
    required this.name,
    required this.jobsCompleted,
    required this.totalEarned,
    required this.ongoingJob,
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
                  Text(
                    "Jobs completed: $jobsCompleted",
                    style: const TextStyle(
                      fontSize: 12,
                      color: ReallyColors.semiTransparent2,
                    ),
                  ),
                  Text(
                    "Total earned: $totalEarned",
                    style: const TextStyle(
                      fontSize: 12,
                      color: ReallyColors.semiTransparent2,
                    ),
                  ),
                  Text(
                    "Ongoing job: $ongoingJob",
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
