import 'package:flutter/material.dart';
import 'package:unity/widgets/shared_app_bar.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/models/circle_model.dart';

class CircleGalleryScreen extends StatefulWidget {
  final CircleModel circle;

  const CircleGalleryScreen({super.key, required this.circle});

  @override
  State<CircleGalleryScreen> createState() => _CircleGalleryScreenState();
}

class _CircleGalleryScreenState extends State<CircleGalleryScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  String _selectedTab = 'All';

  final List<GalleryItem> _allItems = [];
  final List<GalleryItem> _photos = [];
  final List<GalleryItem> _videos = [];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadGalleryItems();
    _tabController.addListener(() {
      setState(() {
        switch (_tabController.index) {
          case 0:
            _selectedTab = 'All';
            break;
          case 1:
            _selectedTab = 'Photos';
            break;
          case 2:
            _selectedTab = 'Videos';
            break;
        }
      });
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _loadGalleryItems() {
    // Sample gallery items
    _allItems.addAll([
      GalleryItem(
        id: '1',
        imageUrl: 'assets/unity.png',
        type: 'image',
        date: DateTime.now().subtract(const Duration(days: 5)),
      ),
      GalleryItem(
        id: '2',
        videoUrl: 'assets/unity.png',
        type: 'video',
        date: DateTime.now().subtract(const Duration(days: 4)),
      ),
      GalleryItem(
        id: '3',
        imageUrl: 'assets/unity.png',
        type: 'image',
        date: DateTime.now().subtract(const Duration(days: 3)),
      ),
      GalleryItem(
        id: '4',
        imageUrl: 'assets/unity.png',
        type: 'image',
        date: DateTime.now().subtract(const Duration(days: 2)),
      ),
      GalleryItem(
        id: '5',
        imageUrl: 'assets/unity.png',
        type: 'image',
        date: DateTime.now().subtract(const Duration(days: 1)),
      ),
      GalleryItem(
        id: '6',
        videoUrl: 'assets/unity.png',
        type: 'video',
        date: DateTime.now(),
      ),
      GalleryItem(
        id: '7',
        imageUrl: 'assets/unity.png',
        type: 'image',
        date: DateTime.now(),
      ),
      GalleryItem(
        id: '8',
        imageUrl: 'assets/unity.png',
        type: 'image',
        date: DateTime.now(),
      ),
      GalleryItem(
        id: '9',
        imageUrl: 'assets/unity.png',
        type: 'image',
        date: DateTime.now(),
      ),
    ]);

    _photos.addAll(_allItems.where((item) => item.type == 'image').toList());
    _videos.addAll(_allItems.where((item) => item.type == 'video').toList());
  }

  List<GalleryItem> _getCurrentItems() {
    switch (_selectedTab) {
      case 'Photos':
        return _photos;
      case 'Videos':
        return _videos;
      default:
        return _allItems;
    }
  }

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final size = mediaQuery.size;
    final width = size.width;
    final isTablet = width >= 600;
    final isLargeTablet = width >= 900;

    double scaleFor(double base) => base * (width / 375).clamp(0.85, 1.3);
    final double padding = scaleFor(16);

    // Responsive grid columns
    final int crossAxisCount = isLargeTablet
        ? 4
        : isTablet
        ? 3
        : 2;
    final double childAspectRatio = isTablet ? 1.1 : 1.0;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: SharedAppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Gallery',
          style: AppTypography.title.withColor(Colors.black),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.add, color: Colors.black),
            onPressed: () {
              // Add media functionality
            },
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppColor.buttonbackgroundcolor,
          unselectedLabelColor: Colors.grey.shade600,
          indicatorColor: AppColor.buttonbackgroundcolor,
          tabs: const [
            Tab(text: 'All'),
            Tab(text: 'Photos'),
            Tab(text: 'Videos'),
          ],
        ),
      ),
      body: GridView.builder(
        padding: EdgeInsets.all(padding),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: crossAxisCount,
          crossAxisSpacing: scaleFor(8),
          mainAxisSpacing: scaleFor(8),
          childAspectRatio: childAspectRatio,
        ),
        itemCount: _getCurrentItems().length,
        itemBuilder: (context, index) {
          final item = _getCurrentItems()[index];
          return _buildGalleryItem(item, scaleFor);
        },
      ),
    );
  }

  Widget _buildGalleryItem(GalleryItem item, double Function(double) scaleFor) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (item.type == 'image' && item.imageUrl != null)
              Image.asset(
                item.imageUrl!,
                fit: BoxFit.contain, // Show full image without cutting corners
              )
            else if (item.type == 'video' && item.videoUrl != null)
              Image.asset(
                item.videoUrl!,
                fit: BoxFit.contain, // Show full thumbnail without cropping
              ),
            if (item.type == 'video')
              Container(
                color: Colors.black.withOpacity(0.3),
                child: const Center(
                  child: Icon(
                    Icons.play_circle_outline,
                    color: Colors.white,
                    size: 40,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
