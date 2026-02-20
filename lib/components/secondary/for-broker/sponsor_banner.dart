import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:really/utils/app_provider.dart';
import 'package:really/utils/really_colors.dart';

class SponsorBanner extends StatelessWidget {
  const SponsorBanner({super.key});

  @override
  Widget build(BuildContext context) {
    // In a real app, this would fetch from Firestore based on zip code
    // For now, we mock the location-aware logic
    final userZip =
        context.watch<AppProvider>().userZipCode ?? "No Zip Provided";

    // Logic: Only show if within specific coverage areas (Mocked)
    final bool isSupportedArea =
        userZip.startsWith('9') || userZip.startsWith('3');

    if (!isSupportedArea) {
      return const SizedBox.shrink();
    }

    return Container(
      margin: const EdgeInsets.only(top: 30, bottom: 20),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            ReallyColors.primaryOrange.withValues(alpha: 0.1),
            ReallyColors.darkOrange.withValues(alpha: 0.05),
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: ReallyColors.primaryOrange.withValues(alpha: 0.2),
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: ReallyColors.primaryOrange.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.business_outlined,
              color: ReallyColors.primaryOrange,
              size: 24,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Local Sponsor: Premier Title Co.",
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
                Text(
                  "Priority service for Brokers in $userZip",
                  style: TextStyle(
                    fontSize: 11,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: () {
              // Action: Contact Sponsor
            },
            child: const Text(
              "Contact",
              style: TextStyle(
                color: ReallyColors.primaryOrange,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
