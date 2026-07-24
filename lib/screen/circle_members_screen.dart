import 'package:flutter/material.dart';
import 'package:unity/features/profile/presentation/screens/member_profile_screen.dart';
import 'package:unity/features/profile/presentation/screens/profile_screen.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/features/peers/presentation/bloc/peers_bloc.dart';
import 'package:unity/features/peers/presentation/bloc/peers_state.dart';
import 'package:unity/features/profile/presentation/bloc/profile_bloc.dart';
import 'package:unity/features/profile/presentation/bloc/profile_state.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/models/circle_model.dart';
import 'package:unity/services/connection_service.dart';
import 'package:unity/services/access_control_service.dart';
import 'package:unity/widgets/subscription_bottom_sheet.dart';

class CircleMembersScreen extends StatefulWidget {
  final CircleModel circle;

  const CircleMembersScreen({super.key, required this.circle});

  @override
  State<CircleMembersScreen> createState() => _CircleMembersScreenState();
}

class _CircleMembersScreenState extends State<CircleMembersScreen> {
  final TextEditingController _searchController = TextEditingController();
  final ConnectionService _connectionService = ConnectionService();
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
                  borderSide: BorderSide(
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
            child: ListView.separated(
              padding: EdgeInsets.symmetric(horizontal: padding),
              itemCount: _filteredMembers.length,
              separatorBuilder: (context, index) =>
                  Divider(height: 1, color: Colors.grey.shade100, indent: 70),
              itemBuilder: (context, index) {
                final member = _filteredMembers[index];
                return InkWell(
                  onTap: () {
                    if (!widget.circle.isJoined) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            'You are not a member of this circle. Join the circle to view member profiles.',
                          ),
                          backgroundColor: AppColor.buttonbackgroundcolor,
                        ),
                      );
                      return;
                    }
                    String? currentUserId;
                    try {
                      final peersState = context.read<PeersBloc>().state;
                      if (peersState is PeersLoaded) {
                        currentUserId = peersState.currentUserId;
                      }
                    } catch (_) {}
                    try {
                      if (currentUserId == null) {
                        final profileState = context.read<ProfileBloc>().state;
                        if (profileState is ProfileSuccess) {
                          currentUserId = profileState.profile.id;
                        }
                      }
                    } catch (_) {}

                    if (currentUserId != null && member.id == currentUserId) {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const ProfileScreen(isOwnProfile: true),
                        ),
                      );
                    } else {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) =>
                              MemberProfileScreen(memberId: member.id),
                        ),
                      );
                    }
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Row(
                      children: [
                        // Custom Avatar with Blue Ring
                        Container(
                          width: 52,
                          height: 52,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: const Color(
                                0xFF1E60BF,
                              ).withValues(alpha: 0.3),
                              width: 1.5,
                            ),
                          ),
                          padding: const EdgeInsets.all(2),
                          child: Container(
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color:
                                  (member.avatar.isNotEmpty &&
                                      member.avatar != 'null')
                                  ? Colors.grey.shade100
                                  : const Color(0xFF1E60BF),
                            ),
                            child: ClipOval(
                              child:
                                  (member.avatar.isNotEmpty &&
                                      member.avatar != 'null')
                                  ? Image.network(
                                      member.avatar,
                                      fit: BoxFit.cover,
                                      errorBuilder:
                                          (context, error, stackTrace) =>
                                              Center(
                                                child: Text(
                                                  member.name.isNotEmpty
                                                      ? member.name[0]
                                                            .toUpperCase()
                                                      : '?',
                                                  style: const TextStyle(
                                                    color: Colors.white,
                                                    fontWeight: FontWeight.bold,
                                                    fontSize: 18,
                                                  ),
                                                ),
                                              ),
                                    )
                                  : Center(
                                      child: Text(
                                        member.name.isNotEmpty
                                            ? member.name[0].toUpperCase()
                                            : '?',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 18,
                                        ),
                                      ),
                                    ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                member.name.toUpperCase(),
                                style: AppTypography.titleSmall.bold.copyWith(
                                  color: const Color(0xFF0D1B2A),
                                  fontSize: 14,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  Icon(
                                    Icons.business_center_outlined,
                                    size: 14,
                                    color: Colors.grey.shade500,
                                  ),
                                  const SizedBox(width: 4),
                                  Expanded(
                                    child: Text(
                                      member.companyName ?? member.username,
                                      style: AppTypography.bodySmall.copyWith(
                                        color: Colors.grey.shade600,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Material(
                          color: const Color(0xFF1E60BF),
                          borderRadius: BorderRadius.circular(8),
                          child: InkWell(
                            onTap: () async {
                              try {
                                await AccessControlService.refreshFromServerIfPossible();
                                if (AccessControlService.isFreePeer) {
                                  if (context.mounted) {
                                    showSubscriptionBottomSheet(context);
                                  }
                                  return;
                                }
                                await _connectionService.sendConnectionRequest(
                                  member.id,
                                );
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        'Request sent to ${member.name}',
                                      ),
                                      backgroundColor: AppColor.success,
                                    ),
                                  );
                                }
                              } catch (e) {
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        'Failed to send request: $e',
                                      ),
                                      backgroundColor: AppColor.error,
                                    ),
                                  );
                                }
                              }
                            },
                            borderRadius: BorderRadius.circular(8),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.person_add_alt_1_rounded,
                                    size: 16,
                                    color: Colors.white,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    'Connect',
                                    style: AppTypography.label.bold.copyWith(
                                      color: Colors.white,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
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
