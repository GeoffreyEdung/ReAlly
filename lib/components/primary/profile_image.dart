import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';


class ProfileImage extends StatelessWidget {
  final String? photoURL;
  final double size;

  const ProfileImage({super.key, this.photoURL, required this.size});

  @override
  Widget build(BuildContext context) {
    return photoURL == null
        ? CircleAvatar(
            radius: size,
            backgroundImage:
                const AssetImage("assets/images/profile photo.png"),
          )
        : ClipOval(
            child: CachedNetworkImage(
              imageUrl: photoURL!,
              width: size,
              height: size,
              fit: BoxFit.cover,
              placeholder: (context, url) => const CircularProgressIndicator(),
              errorWidget: (context, url, error) => const Icon(Icons.error),
            ),
          );
  }
}
