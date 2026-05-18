// import 'package:flutter/material.dart';
// import 'package:unity/features/profile/presentation/screens/member_profile_screen.dart';
// import 'package:unity/theme/color/app_color.dart';
// import 'package:unity/theme/typography/app_typography.dart';
// import 'package:unity/theme/avatar/app_avatar_sizes.dart';
// import 'package:unity/services/connection_service.dart';
// import 'package:unity/models/member_model.dart';
// import 'package:unity/services/peer_service.dart';
// import 'package:unity/widgets/user_status_avatar.dart';
// import 'package:unity/widgets/shimmer_widget.dart';
// import 'package:unity/shared_widgets/shared_app_bar.dart';

// class MembersListScreen extends StatefulWidget {
//   const MembersListScreen({super.key});

//   @override
//   State<MembersListScreen> createState() => _MembersListScreenState();
// }

// class _MembersListScreenState extends State<MembersListScreen> {
//   final ConnectionService _connectionService = ConnectionService();
//   final PeerService _peerService = PeerService();
//   final TextEditingController _searchController = TextEditingController();

//   List<MemberListItem> _members = [];
//   List<MemberListItem> _filteredMembers = [];
//   final Set<String> _blockedUserIds = {};
//   bool _isLoading = true;
//   bool _isLoadingMore = false;
//   String? _errorMessage;
//   int _currentPage = 1;
//   bool _hasMoreMembers = true;

//   @override
//   void initState() {
//     super.initState();
//     _loadBlockedUserIds();
//     _loadMembers();
//     _searchController.addListener(_filterMembers);
//   }

//   Future<void> _loadBlockedUserIds() async {
//     try {
//       final blocked = await _peerService.getBlockedPeers();
//       if (mounted) {
//         setState(() {
//           _blockedUserIds.clear();
//           for (var item in blocked) {
//             if (item['id'] != null) {
//               _blockedUserIds.add(item['id'].toString());
//             }
//           }
//         });

//         // Filter current list if already loaded
//         if (_members.isNotEmpty) {
//           setState(() {
//             _members.removeWhere((m) => _blockedUserIds.contains(m.id));
//             _filterMembers();
//           });
//         }
//       }
//     } catch (_) {}
//   }

//   @override
//   void dispose() {
//     _searchController.dispose();
//     super.dispose();
//   }

//   Future<void> _loadMembers() async {
//     setState(() {
//       _isLoading = true;
//       _errorMessage = null;
//       _currentPage = 1;
//     });

//     try {
//       final members = await _connectionService.getAllMembers(
//         page: 1,
//         limit: 20,
//       );
//       if (mounted) {
//         // Filter blocked users
//         final filtered = members
//             .where((m) => !_blockedUserIds.contains(m.id))
//             .toList();

//         setState(() {
//           _members = filtered;
//           _filteredMembers = filtered;
//           _hasMoreMembers = members.length == 20;
//           _isLoading = false;
//         });
//       }
//     } catch (e) {
//       if (mounted) {
//         setState(() {
//           _errorMessage = e.toString().replaceAll('Exception: ', '');
//           _isLoading = false;
//         });
//       }
//     }
//   }

//   Future<void> _loadMoreMembers() async {
//     if (_isLoadingMore || !_hasMoreMembers) return;

//     setState(() {
//       _isLoadingMore = true;
//     });

//     try {
//       _currentPage++;
//       final members = await _connectionService.getAllMembers(
//         page: _currentPage,
//         limit: 20,
//       );
//       if (mounted) {
//         // Filter blocked users
//         final filtered = members
//             .where((m) => !_blockedUserIds.contains(m.id))
//             .toList();

//         setState(() {
//           _members.addAll(filtered);
//           _hasMoreMembers = members.length == 20;
//           _isLoadingMore = false;
//         });
//         // Reapply search filter
//         _filterMembers();
//       }
//     } catch (e) {
//       if (mounted) {
//         setState(() {
//           _isLoadingMore = false;
//         });
//         ScaffoldMessenger.of(
//           context,
//         ).showSnackBar(SnackBar(content: Text('Error loading more: $e')));
//       }
//     }
//   }

//   void _filterMembers() {
//     final query = _searchController.text.toLowerCase();
//     setState(() {
//       if (query.isEmpty) {
//         _filteredMembers = _members;
//       } else {
//         _filteredMembers = _members
//             .where(
//               (MemberListItem member) =>
//                   member.displayName.toLowerCase().contains(query) ||
//                   (member.companyName?.toLowerCase().contains(query) ??
//                       false) ||
//                   (member.city?.toLowerCase().contains(query) ?? false),
//             )
//             .toList();
//       }
//     });
//   }

//   @override
//   Widget build(BuildContext context) {
//     final width = MediaQuery.of(context).size.width;
//     double scaleFor(double base) => base * (width / 375).clamp(0.85, 1.3);

//     return Scaffold(
//       backgroundColor: Colors.grey.shade50,
//       appBar: SharedAppBar(
//         backgroundColor: Colors.white,
//         elevation: 0,
//         leading: IconButton(
//           icon: const Icon(Icons.arrow_back, color: Colors.black),
//           onPressed: () => Navigator.pop(context),
//         ),
//         title: Text('All Members', style: AppTypography.appBarTitle),
//         actions: [
//           IconButton(
//             icon: const Icon(Icons.refresh, color: Colors.black),
//             onPressed: _loadMembers,
//           ),
//           const SizedBox(width: 8),
//         ],
//       ),
//       body: Column(
//         children: [
//           // Search bar
//           Container(
//             margin: const EdgeInsets.all(16),
//             decoration: BoxDecoration(
//               color: Colors.white,
//               borderRadius: BorderRadius.circular(16),
//               border: Border.all(color: Colors.grey.shade200, width: 1),
//               boxShadow: [
//                 BoxShadow(
//                   color: Colors.black.withValues(alpha: 0.03),
//                   blurRadius: 10,
//                   offset: const Offset(0, 2),
//                 ),
//               ],
//             ),
//             child: TextField(
//               controller: _searchController,
//               decoration: InputDecoration(
//                 hintText: 'Search by name, company, or city...',
//                 hintStyle: AppTypography.bodySmall.copyWith(
//                   color: Colors.grey.shade500,
//                 ),
//                 prefixIcon: Icon(
//                   Icons.search,
//                   color: Colors.grey.shade600,
//                   size: 20,
//                 ),
//                 border: InputBorder.none,
//                 enabledBorder: InputBorder.none,
//                 focusedBorder: InputBorder.none,
//                 contentPadding: const EdgeInsets.symmetric(
//                   horizontal: 16,
//                   vertical: 14,
//                 ),
//               ),
//             ),
//           ),

//           // Members list
//           Expanded(
//             child: _isLoading
//                 ? _buildShimmer(scaleFor)
//                 : _errorMessage != null
//                 ? _buildErrorState()
//                 : _filteredMembers.isEmpty
//                 ? _buildEmptyState()
//                 : _buildMembersList(),
//           ),
//         ],
//       ),
//     );
//   }

//   Widget _buildShimmer(double Function(double) scaleFor) {
//     return ListView.builder(
//       padding: EdgeInsets.symmetric(horizontal: scaleFor(16)),
//       itemCount: 8,
//       itemBuilder: (context, index) {
//         return Container(
//           margin: EdgeInsets.only(bottom: scaleFor(12)),
//           decoration: BoxDecoration(
//             color: Colors.white,
//             borderRadius: BorderRadius.circular(20),
//             boxShadow: [
//               BoxShadow(
//                 color: Colors.black.withValues(alpha: 0.06),
//                 blurRadius: 15,
//                 offset: const Offset(0, 4),
//               ),
//             ],
//           ),
//           child: Padding(
//             padding: EdgeInsets.all(scaleFor(16)),
//             child: Row(
//               children: [
//                 ShimmerContainer(
//                   width: scaleFor(60),
//                   height: scaleFor(60),
//                   borderRadius: scaleFor(30),
//                 ),
//                 SizedBox(width: scaleFor(16)),
//                 Expanded(
//                   child: Column(
//                     crossAxisAlignment: CrossAxisAlignment.start,
//                     children: [
//                       ShimmerContainer(
//                         width: double.infinity,
//                         height: scaleFor(18),
//                         borderRadius: scaleFor(9),
//                       ),
//                       SizedBox(height: scaleFor(8)),
//                       ShimmerContainer(
//                         width: scaleFor(200),
//                         height: scaleFor(13),
//                         borderRadius: scaleFor(6.5),
//                       ),
//                       SizedBox(height: scaleFor(4)),
//                       ShimmerContainer(
//                         width: scaleFor(150),
//                         height: scaleFor(13),
//                         borderRadius: scaleFor(6.5),
//                       ),
//                     ],
//                   ),
//                 ),
//               ],
//             ),
//           ),
//         );
//       },
//     );
//   }

//   Widget _buildErrorState() {
//     return Center(
//       child: Padding(
//         padding: const EdgeInsets.all(24),
//         child: Column(
//           mainAxisAlignment: MainAxisAlignment.center,
//           children: [
//             Icon(Icons.error_outline, size: 64, color: Colors.red.shade300),
//             const SizedBox(height: 16),
//             Text(
//               _errorMessage ?? 'Error loading members',
//               style: AppTypography.bodySmall.copyWith(
//                 color: Colors.grey.shade600,
//               ),
//               textAlign: TextAlign.center,
//             ),
//             const SizedBox(height: 16),
//             ElevatedButton(
//               onPressed: _loadMembers,
//               style: ElevatedButton.styleFrom(
//                 backgroundColor: AppColor.buttonbackgroundcolor,
//               ),
//               child: const Text('Retry'),
//             ),
//           ],
//         ),
//       ),
//     );
//   }

//   Widget _buildEmptyState() {
//     return Center(
//       child: Padding(
//         padding: const EdgeInsets.all(24),
//         child: Column(
//           mainAxisAlignment: MainAxisAlignment.center,
//           children: [
//             Icon(Icons.people_outline, size: 80, color: Colors.grey.shade400),
//             const SizedBox(height: 16),
//             Text('No members found', style: AppTypography.title),
//             const SizedBox(height: 8),
//             Text(
//               'Try adjusting your search',
//               style: AppTypography.bodySmall.copyWith(
//                 color: Colors.grey.shade600,
//               ),
//               textAlign: TextAlign.center,
//             ),
//           ],
//         ),
//       ),
//     );
//   }

//   Widget _buildMembersList() {
//     // Add 1 to item count if there are more members to load
//     final itemCount = _hasMoreMembers
//         ? _filteredMembers.length + 1
//         : _filteredMembers.length;

//     return RefreshIndicator(
//       onRefresh: _loadMembers,
//       child: ListView.builder(
//         padding: const EdgeInsets.symmetric(horizontal: 16),
//         itemCount: itemCount,
//         itemBuilder: (context, index) {
//           // Show loading button at the end if there are more members
//           if (index == _filteredMembers.length) {
//             return _buildLoadMoreButton();
//           }

//           final member = _filteredMembers[index];

//           // Auto-load more when user is within 5 items of the end
//           if (index == _filteredMembers.length - 5 &&
//               _hasMoreMembers &&
//               !_isLoadingMore) {
//             _loadMoreMembers();
//           }

//           return _buildMemberCard(member);
//         },
//       ),
//     );
//   }

//   Widget _buildLoadMoreButton() {
//     return Padding(
//       padding: const EdgeInsets.symmetric(vertical: 16),
//       child: _isLoadingMore
//           ? const Center(
//               child: SizedBox(
//                 height: 40,
//                 width: 40,
//                 child: CircularProgressIndicator(strokeWidth: 2),
//               ),
//             )
//           : Center(
//               child: ElevatedButton.icon(
//                 onPressed: _loadMoreMembers,
//                 icon: const Icon(Icons.add),
//                 label: const Text('Load More Members'),
//               ),
//             ),
//     );
//   }

//   Widget _buildMemberCard(MemberListItem member) {
//     return Container(
//       margin: const EdgeInsets.only(bottom: 12),
//       decoration: BoxDecoration(
//         color: Colors.white,
//         borderRadius: BorderRadius.circular(20),
//         boxShadow: [
//           BoxShadow(
//             color: Colors.black.withValues(alpha: 0.06),
//             blurRadius: 15,
//             offset: const Offset(0, 4),
//           ),
//         ],
//       ),
//       child: Material(
//         color: Colors.transparent,
//         child: InkWell(
//           onTap: () {
//             Navigator.push(
//               context,
//               MaterialPageRoute(
//                 builder: (context) => MemberProfileScreen(memberId: member.id),
//               ),
//             );
//           },
//           borderRadius: BorderRadius.circular(20),
//           child: Padding(
//             padding: const EdgeInsets.all(16),
//             child: Row(
//               children: [
//                 // Profile Picture
//                 Container(
//                   decoration: BoxDecoration(
//                     shape: BoxShape.circle,
//                     border: Border.all(
//                       color: AppColor.buttonbackgroundcolor.withValues(
//                         alpha: 0.3,
//                       ),
//                       width: 2,
//                     ),
//                   ),
//                   child: UserStatusAvatar(
//                     userId: member.id,
//                     avatarUrl: member.profilePhotoUrl ?? '',
//                     userName: member.displayName,
//                     medalRank: member.medalRank,
//                     size: AppAvatarSizes.getDiameter(AppAvatarSizes.large),
//                   ),
//                 ),
//                 const SizedBox(width: 16),
//                 // Name and Info
//                 Expanded(
//                   child: Column(
//                     crossAxisAlignment: CrossAxisAlignment.start,
//                     children: [
//                       Row(
//                         crossAxisAlignment: CrossAxisAlignment.center,
//                         children: [
//                           Flexible(
//                             child: Text(
//                               member.displayName,
//                               style: AppTypography.listTitle.copyWith(
//                                 fontWeight: FontWeight.w600,
//                               ),
//                               overflow: TextOverflow.ellipsis,
//                             ),
//                           ),
//                         ],
//                       ),
//                       if (member.companyName != null) ...[
//                         const SizedBox(height: 4),
//                         Row(
//                           children: [
//                             Icon(
//                               Icons.business,
//                               size: 14,
//                               color: Colors.grey.shade600,
//                             ),
//                             const SizedBox(width: 4),
//                             Expanded(
//                               child: Text(
//                                 member.companyName!,
//                                 style: AppTypography.listSubtitle.copyWith(
//                                   color: Colors.grey.shade700,
//                                 ),
//                                 maxLines: 1,
//                                 overflow: TextOverflow.ellipsis,
//                               ),
//                             ),
//                           ],
//                         ),
//                       ],
//                       if (member.city != null) ...[
//                         const SizedBox(height: 4),
//                         Row(
//                           children: [
//                             Icon(
//                               Icons.location_on,
//                               size: 14,
//                               color: Colors.grey.shade600,
//                             ),
//                             const SizedBox(width: 4),
//                             Text(
//                               member.city!,
//                               style: AppTypography.listSubtitle.copyWith(
//                                 color: Colors.grey.shade600,
//                               ),
//                             ),
//                           ],
//                         ),
//                       ],
//                     ],
//                   ),
//                 ),
//                 // Arrow icon
//                 Icon(
//                   Icons.arrow_forward_ios,
//                   size: 16,
//                   color: Colors.grey.shade400,
//                 ),
//               ],
//             ),
//           ),
//         ),
//       ),
//     );
//   }
// }
