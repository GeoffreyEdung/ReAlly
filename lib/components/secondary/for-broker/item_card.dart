import 'package:flutter/material.dart';
import 'package:really/utils/images.dart';

class AgentItemCard extends StatelessWidget {
  final String? imagePath;
  final String? address;
  final String? type;
  final String? status;
  final String? pickupDate;

  const AgentItemCard({
    super.key,
    this.imagePath,
    this.address,
    this.type,
    this.status,
    this.pickupDate,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 15),
      padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 10),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color:
              Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.05),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.asset(
              Images.lockBox,
              width: 80,
              height: 80,
              fit: BoxFit.cover,
            ),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  address ?? "Property Address",
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 5),
                Text("Type: ${type ?? 'Unknown'}"),
                Text("Status: ${status ?? 'Pending'}"),
                Text("Pickup: ${pickupDate ?? 'Not scheduled'}"),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
