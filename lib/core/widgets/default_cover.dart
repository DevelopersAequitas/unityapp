import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../services/default_covers.dart';
export '../services/default_covers.dart' show CoverCategory;

class DefaultCover extends StatelessWidget {
  final CoverCategory category;
  final Widget fallback;
  const DefaultCover(this.category, {super.key, required this.fallback});

  @override
  Widget build(BuildContext context) => FutureBuilder<CoverCatalog>(
    future: DefaultCovers.load(category),
    builder: (context, snapshot) {
      final url = snapshot.data?.primary?.url;
      if (url == null || snapshot.connectionState != ConnectionState.done) {
        return fallback;
      }
      return CachedNetworkImage(
        imageUrl: url,
        width: double.infinity,
        height: double.infinity,
        fit: BoxFit.cover,
        placeholder: (_, _) => fallback,
        errorWidget: (_, _, _) => fallback,
      );
    },
  );
}
