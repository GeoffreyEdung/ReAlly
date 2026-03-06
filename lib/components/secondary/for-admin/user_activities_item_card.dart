import 'package:flutter/material.dart';
import 'package:really/components/primary/profile_image.dart';

class UserActivitiesItemCard extends StatelessWidget {
  final String name;
  final String jobsCompleted;
  final String totalEarned;
  final String ongoingJob;
  final String? photoURL;
  final VoidCallback? onTap;
  final Color? statusColor;

  const UserActivitiesItemCard({
    super.key,
    required this.name,
    required this.jobsCompleted,
    required this.totalEarned,
    required this.ongoingJob,
    this.photoURL,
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
            ProfileImage(
              photoURL: photoURL,
              size: 50, // Half of 100 radius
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
                    style: TextStyle(
                      fontSize: 12,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                  Text(
                    "Total earned: $totalEarned",
                    style: TextStyle(
                      fontSize: 12,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                  Text(
                    "Ongoing job: $ongoingJob",
                    style: TextStyle(
                      fontSize: 12,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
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
