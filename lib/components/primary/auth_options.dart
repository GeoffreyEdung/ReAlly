import 'package:flutter/material.dart';

class AuthOptionsBox extends StatelessWidget {
  final String image;
  final String boxText;
  final VoidCallback onTap;

  const AuthOptionsBox({
    super.key,
    required this.image,
    required this.boxText,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        height: 50,
        width: MediaQuery.of(context).size.width - 80,
        decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(5),
            border: Border.all(color: Colors.grey, width: 1)),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Image.asset(image, height: 15, width: 15),
            SizedBox(width: 5),
            Text(
              boxText,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
            )
          ],
        ),
      ),
    );
  }
}
