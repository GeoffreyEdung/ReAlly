import 'package:flutter/material.dart';

class RoleOptionsBox extends StatelessWidget {
  final String boxText;
  final VoidCallback onTap;

  const RoleOptionsBox({
    super.key,
    required this.boxText,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        InkWell(
          onTap: onTap,
          child: Container(
            padding: EdgeInsets.only(right: 15, left: 15),
            height: 40,
            width: MediaQuery.of(context).size.width,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.grey, width: 1)
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.start,
              children: [
                SizedBox(width: 5),
                Text(boxText, style: const TextStyle(fontSize: 14),)
              ],
            ),
          ),
        ),
        SizedBox(height: 15),
      ],
    );
  }
}