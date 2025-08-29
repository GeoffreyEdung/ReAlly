import 'package:flutter/material.dart';
import 'package:really/utils/images.dart';
import 'package:really/utils/really_colors.dart';

class BookingsCard extends StatelessWidget {
  final String? imagePath;
  final String? address;
  final String? type;
  final String? status;
  final String? date;

  const BookingsCard({
    super.key,
    this.imagePath,
    this.address,
    this.type,
    this.status,
    this.date,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          margin: const EdgeInsets.only(bottom: 15),
          padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 10),
          decoration: BoxDecoration(
            border: Border.all(color: ReallyColors.lightGray4),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: Image.asset(
                  Images.lockBox,
                  width: 100,
                  height: 100,
                  fit: BoxFit.cover,
                ),
              ),
              const SizedBox(width: 20),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      address ?? "",
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      "Type: $type",
                      style: TextStyle(fontSize: 12),
                    ),
                    Text(
                      "Status: $status",
                      style: TextStyle(fontSize: 12),
                    ),
                    Text(
                      date ?? "",
                      style: TextStyle(fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 10,
        )
      ],
    );
  }
}
