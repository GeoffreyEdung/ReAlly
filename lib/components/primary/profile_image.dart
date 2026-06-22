import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';


class ProfileImage extends StatelessWidget {
  final String? photoURL;
  final double size;

  const ProfileImage({super.key, this.photoURL, required this.size});

  @override
  Widget build(BuildContext context) {
    return (photoURL == null || photoURL!.trim().isEmpty)
        ? CircleAvatar(
            radius: size / 2,
            backgroundImage:
                const AssetImage("assets/images/profile photo.png"),
          )
        : ClipOval(
            child: Image.network(
              photoURL!,
              width: size,
              height: size,
              fit: BoxFit.cover,
              loadingBuilder: (context, child, loadingProgress) {
                if (loadingProgress == null) return child;
                return SizedBox(
                  width: size,
                  height: size,
                  child: Center(
                    child: CircularProgressIndicator(
                      value: loadingProgress.expectedTotalBytes != null
                          ? loadingProgress.cumulativeBytesLoaded /
                              (loadingProgress.expectedTotalBytes ?? 1)
                          : null,
                    ),
                  ),
                );
              },
              errorBuilder: (context, error, stackTrace) => Container(
                width: size,
                height: size,
                color: Colors.grey[300],
                child: const Icon(Icons.person, color: Colors.grey),
              ),
            ),
          );
  }
}
