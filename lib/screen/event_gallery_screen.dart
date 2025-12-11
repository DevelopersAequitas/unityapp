import 'package:flutter/material.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/widgets/bottom_nav_bar.dart';

class EventGalleryScreen extends StatelessWidget {
  const EventGalleryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // Sample gallery items (images and videos)
    final List<GalleryItem> galleryItems = [
      GalleryItem(id: '1', type: 'image', url: 'assets/unity.png'),
      GalleryItem(id: '2', type: 'video', url: 'assets/unity.png'),
      GalleryItem(id: '3', type: 'image', url: 'assets/unity.png'),
      GalleryItem(id: '4', type: 'image', url: 'assets/unity.png'),
      GalleryItem(id: '5', type: 'video', url: 'assets/unity.png'),
      GalleryItem(id: '6', type: 'image', url: 'assets/unity.png'),
      GalleryItem(id: '7', type: 'image', url: 'assets/unity.png'),
      GalleryItem(id: '8', type: 'video', url: 'assets/unity.png'),
    ];

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Event Gallery',
          style: TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.w600,
            fontSize: 18,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.filter_list, color: Colors.black),
            onPressed: () {
              // Filter functionality
            },
          ),
        ],
      ),
      body: GridView.builder(
        padding: const EdgeInsets.all(8),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 8,
          mainAxisSpacing: 8,
        ),
        itemCount: galleryItems.length,
        itemBuilder: (context, index) {
          final item = galleryItems[index];
          return _buildGalleryItem(item);
        },
      ),
      bottomNavigationBar: BottomNavBar(
        currentIndex: 2,
        onTap: (index) {},
      ),
    );
  }

  Widget _buildGalleryItem(GalleryItem item) {
    return Stack(
      fit: StackFit.expand,
      children: [
        Container(
          decoration: BoxDecoration(
            color: Colors.grey.shade200,
            borderRadius: BorderRadius.circular(8),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.asset(
              item.url,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) {
                return Container(
                  color: Colors.grey.shade300,
                  child: const Icon(Icons.image, size: 48, color: Colors.grey),
                );
              },
            ),
          ),
        ),
        if (item.type == 'video')
          Container(
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.3),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Center(
              child: Icon(
                Icons.play_circle_filled,
                size: 48,
                color: Colors.white,
              ),
            ),
          ),
      ],
    );
  }
}

class GalleryItem {
  final String id;
  final String type; // 'image' or 'video'
  final String url;

  GalleryItem({
    required this.id,
    required this.type,
    required this.url,
  });
}

