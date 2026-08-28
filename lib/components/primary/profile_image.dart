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
            child: CachedNetworkImage(
              imageUrl: photoURL!,
              width: size,
              height: size,
              fit: BoxFit.cover,
              placeholder: (context, url) => SizedBox(
                width: size,
                height: size,
                child: const Center(
                  child: CircularProgressIndicator(),
                ),
              ),
              errorWidget: (context, url, error) => Container(
                width: size,
                height: size,
                color: Colors.grey[300],
                child: const Icon(Icons.person, color: Colors.grey),
              ),
            ),
          );
  }
}
