import 'package:flutter/material.dart';
import 'package:unity/widgets/shared_app_bar.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/screen/member_profile_screen.dart';
import 'package:unity/models/circle_model.dart';

class CircleMembersScreen extends StatefulWidget {
  final CircleModel circle;

  const CircleMembersScreen({super.key, required this.circle});

  @override
  State<CircleMembersScreen> createState() => _CircleMembersScreenState();
}

class _CircleMembersScreenState extends State<CircleMembersScreen> {
  final TextEditingController _searchController = TextEditingController();
  List<CircleMember> _filteredMembers = [];

  @override
  void initState() {
    super.initState();
    _filteredMembers = widget.circle.members;
    _searchController.addListener(_filterMembers);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _filterMembers() {
    final query = _searchController.text.toLowerCase();
    setState(() {
      if (query.isEmpty) {
        _filteredMembers = widget.circle.members;
      } else {
        _filteredMembers = widget.circle.members
            .where(
              (member) =>
                  member.name.toLowerCase().contains(query) ||
                  member.username.toLowerCase().contains(query),
            )
            .toList();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final size = mediaQuery.size;
    final width = size.width;

    double scaleFor(double base) => base * (width / 375).clamp(0.85, 1.3);
    final double padding = scaleFor(16);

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
          'Members',
          style: AppTypography.title.withColor(Colors.black),
        ),
      ),
      body: Column(
        children: [
          // Search Bar
          Padding(
            padding: EdgeInsets.all(padding),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search members...',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: Colors.grey.shade300),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: Colors.grey.shade300),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(
                    color: AppColor.buttonbackgroundcolor,
                  ),
                ),
                filled: true,
                fillColor: Colors.grey.shade50,
                contentPadding: EdgeInsets.symmetric(
                  horizontal: scaleFor(16),
                  vertical: scaleFor(12),
                ),
              ),
            ),
          ),

          // Members List
          Expanded(
            child: ListView.builder(
              padding: EdgeInsets.symmetric(horizontal: padding),
              itemCount: _filteredMembers.length,
              itemBuilder: (context, index) {
                final member = _filteredMembers[index];
                final ImageProvider avatarProvider =
                    member.avatar.isNotEmpty && member.avatar.startsWith('http')
                    ? NetworkImage(member.avatar)
                    : const AssetImage('assets/peersuser.png');

                return Card(
                  margin: EdgeInsets.only(bottom: scaleFor(12)),
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(color: Colors.grey.shade200),
                  ),
                  child: ListTile(
                    contentPadding: EdgeInsets.all(scaleFor(12)),
                    leading: CircleAvatar(
                      radius: scaleFor(25),
                      backgroundImage: avatarProvider,
                    ),
                    title: Text(member.name, style: AppTypography.titleSmall),
                    subtitle: Text(
                      member.username,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.body.withColor(Colors.grey.shade600),
                    ),
                    trailing: Container(
                      padding: EdgeInsets.all(scaleFor(6)),
                      decoration: BoxDecoration(
                        color: AppColor.backgroundLight,
                        borderRadius: BorderRadius.circular(scaleFor(6)),
                      ),
                      child: Icon(
                        Icons.arrow_forward_ios,
                        size: scaleFor(12),
                        color: AppColor.iconSecondary,
                      ),
                    ),
                    onTap: () {
                      if (!widget.circle.isJoined) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'You are not a member of this circle. Join the circle to view member profiles.',
                            ),
                            backgroundColor: AppColor.buttonbackgroundcolor,
                          ),
                        );
                        return;
                      }
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) =>
                              MemberProfileScreen(memberId: member.id),
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
