import 'package:flutter/material.dart';
import 'package:really/components/primary/profile_image.dart';
import 'package:really/utils/really_colors.dart';

class FreelancerItemCard extends StatelessWidget {
  final String? imagePath;
  final String? address;
  final String? type;
  final String? status;
  final String? date;
  final String? price;
  final VoidCallback? onTap;

  const FreelancerItemCard({
    super.key,
    this.imagePath,
    this.address,
    this.type,
    this.status,
    this.date,
    this.price,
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
            if (imagePath != null && imagePath!.isNotEmpty)
              ProfileImage(
                photoURL: imagePath,
                size: 45,
              )
            else
              Container(
                width: 45,
                height: 45,
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.work_outline,
                  color: Theme.of(context).colorScheme.primary,
                  size: 24,
                ),
              ),
            const SizedBox(width: 20),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    address ?? "No Address Provided",
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    "Type: ${type ?? 'Unknown'}",
                    style: TextStyle(color: ReallyColors.semiTransparent2),
                  ),
                  Text(
                    "Status: ${status ?? 'Pending'}",
                    style: TextStyle(color: ReallyColors.semiTransparent2),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        "Date: ${date ?? 'Not set'}",
                        style: TextStyle(color: ReallyColors.semiTransparent2),
                      ),
                      if (price != null)
                        Text(
                          price!,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: ReallyColors.deepBlue2,
                          ),
                        ),
                    ],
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
