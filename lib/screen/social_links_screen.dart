import 'package:flutter/material.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/models/profile_model.dart';

class SocialLinksScreen extends StatefulWidget {
  final List<SocialLink> socialLinks;

  const SocialLinksScreen({super.key, required this.socialLinks});

  @override
  State<SocialLinksScreen> createState() => _SocialLinksScreenState();
}

class _SocialLinksScreenState extends State<SocialLinksScreen> {
  late List<SocialLink> _socialLinks;

  @override
  void initState() {
    super.initState();
    _socialLinks = List.from(widget.socialLinks);
  }

  IconData _getIcon(String iconName) {
    switch (iconName.toLowerCase()) {
      case 'instagram':
        return Icons.camera_alt;
      case 'twitter':
        return Icons.alternate_email;
      case 'linkedin':
        return Icons.business;
      default:
        return Icons.link;
    }
  }

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final size = mediaQuery.size;
    final width = size.width;

    double scaleFor(double base) => base * (width / 375).clamp(0.85, 1.3);
    final double padding = scaleFor(16);
    final double titleFontSize = scaleFor(18);
    final double descriptionFontSize = scaleFor(14);
    final double buttonFontSize = scaleFor(16);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Social Links',
          style: TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.w600,
            fontSize: titleFontSize,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(padding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Connect your social media to share with the community.',
              style: TextStyle(
                fontSize: descriptionFontSize,
                color: Colors.grey.shade600,
              ),
            ),
            SizedBox(height: scaleFor(24)),

            // Social Links List
            ..._socialLinks.map((link) => Card(
                  margin: EdgeInsets.only(bottom: scaleFor(12)),
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(color: Colors.grey.shade200),
                  ),
                  child: ListTile(
                    contentPadding: EdgeInsets.all(scaleFor(12)),
                    leading: Container(
                      width: scaleFor(48),
                      height: scaleFor(48),
                      decoration: BoxDecoration(
                        color: AppColor.buttonbackgroundcolor.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(
                        _getIcon(link.icon),
                        color: AppColor.buttonbackgroundcolor,
                        size: scaleFor(24),
                      ),
                    ),
                    title: Text(
                      link.platform,
                      style: TextStyle(
                        fontSize: scaleFor(16),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: Text(
                      link.username,
                      style: TextStyle(
                        fontSize: scaleFor(14),
                        color: Colors.grey.shade600,
                      ),
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: Icon(Icons.edit, size: scaleFor(20), color: Colors.grey.shade600),
                          onPressed: () {
                            // Edit functionality
                          },
                        ),
                        IconButton(
                          icon: Icon(Icons.delete, size: scaleFor(20), color: Colors.red),
                          onPressed: () {
                            setState(() {
                              _socialLinks.remove(link);
                            });
                          },
                        ),
                      ],
                    ),
                  ),
                )),

            SizedBox(height: scaleFor(24)),

            // Add New Social Link Button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColor.buttonbackgroundcolor,
                  padding: EdgeInsets.symmetric(vertical: scaleFor(16)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: () {
                  _showAddSocialLinkDialog(scaleFor, buttonFontSize);
                },
                child: Text(
                  'Add New Social Link',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: buttonFontSize,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showAddSocialLinkDialog(double Function(double) scaleFor, double buttonFontSize) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add Social Link'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              decoration: const InputDecoration(labelText: 'Platform'),
            ),
            SizedBox(height: scaleFor(16)),
            TextField(
              decoration: const InputDecoration(labelText: 'Username/Profile'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              // Add link functionality
              Navigator.pop(context);
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }
}

