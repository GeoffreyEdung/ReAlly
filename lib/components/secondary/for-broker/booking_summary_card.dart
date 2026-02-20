import 'package:flutter/material.dart';
import 'package:really/utils/really_colors.dart';

class BookingSummaryCard extends StatelessWidget {
  final String title;
  final String address;
  final String dateTime;
  final String type;

  const BookingSummaryCard({
    super.key,
    required this.title,
    required this.address,
    required this.dateTime,
    required this.type,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        border: Border.all(color: ReallyColors.lightGray2),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Text(address),
          Text(dateTime),
          Text(type),
        ],
      ),
    );
  }
}
