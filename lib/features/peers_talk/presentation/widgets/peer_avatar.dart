import 'package:flutter/material.dart';
import '../../../../core/widgets/app_avatar.dart';

/// The app's usual avatar: a cached photo, or initials while it loads and when
/// there is none.
class PeerAvatar extends StatelessWidget {
  const PeerAvatar({
    super.key,
    required this.name,
    this.photoUrl,
    this.radius = 24,
  });
  final String name;
  final String? photoUrl;
  final double radius;

  @override
  Widget build(BuildContext context) =>
      AppAvatar(imageUrl: photoUrl, name: name, size: radius * 2);
}
