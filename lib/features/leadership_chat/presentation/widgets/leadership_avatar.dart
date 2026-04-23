import 'package:flutter/material.dart';

class LeadershipAvatar extends StatelessWidget {
  final String? url;
  const LeadershipAvatar({super.key, this.url});

  @override
  Widget build(BuildContext context) {
    final bool hasValidUrl = url != null && url!.isNotEmpty && url!.startsWith('http');
    
    return Container(
      width: 28,
      height: 28,
      decoration: BoxDecoration(
        color: Colors.grey[200],
        shape: BoxShape.circle,
        image: hasValidUrl ? DecorationImage(image: NetworkImage(url!), fit: BoxFit.cover) : null,
      ),
      child: !hasValidUrl ? const Icon(Icons.person, size: 16, color: Colors.grey) : null,
    );
  }
}
