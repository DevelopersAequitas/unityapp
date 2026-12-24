import 'package:flutter/material.dart';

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
  Widget build(BuildContext context) {
    final url = Uri.tryParse(photoUrl ?? '');
    final label = name.trim();
    return CircleAvatar(
      radius: radius,
      foregroundImage: url?.scheme == 'https'
          ? NetworkImage(url.toString())
          : null,
      child: Text(label.isEmpty ? '?' : label.characters.first),
    );
  }
}
