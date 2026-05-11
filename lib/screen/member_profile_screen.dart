// import 'package:flutter/material.dart';
// import 'package:unity/widgets/user_status_avatar.dart';
// import 'package:unity/theme/color/app_color.dart';
// import 'package:unity/theme/typography/app_typography.dart';
// import 'package:unity/services/connection_service.dart';
// import 'package:unity/services/api_service.dart';
// import 'package:unity/models/member_model.dart';
// import 'package:unity/shared_widgets/shared_app_bar.dart';
// import 'package:unity/widgets/shimmer_widget.dart';
// import 'package:unity/widgets/full_screen_image_viewer.dart';
// import 'package:unity/widgets/expandable_text.dart';
// import 'package:url_launcher/url_launcher.dart';
// import 'dart:convert';
// import 'package:unity/services/chat_service.dart';
// import 'package:unity/services/profile_service.dart';
// import 'package:unity/screen/chat_screen.dart';
// import 'package:unity/models/chat_models.dart';
// import 'package:unity/services/access_control_service.dart';
// import 'package:unity/widgets/subscription_bottom_sheet.dart';
// import 'package:unity/widgets/schedule_meeting_dialog.dart';
// import 'package:unity/services/peer_service.dart';

// class MemberProfileScreen extends StatefulWidget {
//   final String memberId;
//   final VoidCallback? onConnectionStatusChanged; // Callback to notify parent

//   const MemberProfileScreen({
//     super.key,
//     required this.memberId,
//     this.onConnectionStatusChanged,
//   });

//   @override
//   State<MemberProfileScreen> createState() => _MemberProfileScreenState();
// }

// class _MemberProfileScreenState extends State<MemberProfileScreen> {
//   static final Set<String> _followedMemberIds = <String>{};

//   final ConnectionService _connectionService = ConnectionService();
//   final ApiService _apiService = ApiService();
//   final ChatService _chatService = ChatService();
//   final PeerService _peerService = PeerService();
//   final ProfileService _profileService = ProfileService();

//   MemberDetail? _member;
//   bool _isLoading = true;
//   String? _errorMessage;
//   bool _isConnecting = false;
//   String? _connectionStatus; // 'connected', 'pending', 'none'
//   bool _isBlockedByMe = false;
//   bool _isBlocking = false;
//   bool _isFollowing = false;

//   static const String defaultUserImage = 'assets/peersuser.png';

//   @override
//   void initState() {
//     super.initState();
//     _loadMemberDetails();
//   }

//   @override
//   void didChangeDependencies() {
//     super.didChangeDependencies();
//     // Re-check connection status when screen becomes visible again
//     // This ensures status is updated when navigating back from other screens
//     if (_member != null) {
//       // Small delay to ensure any pending requests are saved
//       Future.delayed(const Duration(milliseconds: 300), () {
//         if (mounted) {
//           // Always check connection status to ensure it's up to date
//           _checkConnectionStatus();
//         }
//       });
//     }
//   }

//   Future<void> _checkConnectionStatus() async {
//     try {
//       // Check if this member is in the current user's connections
//       final connections = await _connectionService.getMyConnections();
//       final isConnected = connections.any((conn) => conn.id == widget.memberId);

//       if (isConnected) {
//         if (mounted) {
//           setState(() {
//             _connectionStatus = 'connected';
//           });
//         }
//         return;
//       }

//       // Check if there's a pending request from this member
//       final requests = await _connectionService.getConnectionRequests();
//       final hasPendingRequestFromMember = requests.any(
//         (req) => req.requester.id == widget.memberId,
//       );

//       // Check if current user sent a request to this member
//       bool hasSentRequest = false;
//       try {
//         final response = await _apiService.get(
//           '/connections/sent',
//           requiresAuth: true,
//         );
//         if (response.statusCode == 200 || response.statusCode == 201) {
//           final data = jsonDecode(response.body);
//           List<dynamic> items = [];

//           // Extract items from various response structures
//           if (data is Map<String, dynamic>) {
//             if (data.containsKey('data')) {
//               if (data['data'] is List) {
//                 items = data['data'] as List<dynamic>;
//               } else if (data['data'] is Map &&
//                   data['data'].containsKey('items')) {
//                 items = data['data']['items'] as List<dynamic>;
//               } else if (data['data'] is Map &&
//                   data['data'].containsKey('data')) {
//                 final nestedData = data['data']['data'];
//                 if (nestedData is List) {
//                   items = nestedData;
//                 }
//               }
//             } else if (data.containsKey('items')) {
//               items = data['items'] as List<dynamic>;
//             }
//           } else if (data is List) {
//             items = data;
//           }

//           hasSentRequest = items.any((item) {
//             if (item is Map<String, dynamic>) {
//               // Check addressee (person who received the request) - this is the member we sent to
//               final addressee = item['addressee'];
//               if (addressee != null && addressee is Map<String, dynamic>) {
//                 final addresseeId = addressee['id']?.toString();
//                 if (addresseeId == widget.memberId) {
//                   return true;
//                 }
//               }
//               // Fallback to old structure
//               final toUser = item['to_user'] ?? item['user'];
//               if (toUser != null && toUser is Map<String, dynamic>) {
//                 final toUserId = toUser['id']?.toString();
//                 if (toUserId == widget.memberId) {
//                   return true;
//                 }
//               }
//               // Also check direct id field if structure is different
//               final directId = item['id']?.toString();
//               if (directId == widget.memberId) {
//                 return true;
//               }
//             }
//             return false;
//           });

//           debugPrint(
//             'Checked sent requests for member ${widget.memberId}: hasSentRequest = $hasSentRequest',
//           );
//         }
//       } catch (e) {
//         debugPrint('Error checking sent requests: $e');
//       }

//       if (mounted) {
//         setState(() {
//           _connectionStatus = (hasPendingRequestFromMember || hasSentRequest)
//               ? 'pending'
//               : 'none';
//         });
//       }
//     } catch (e) {
//       debugPrint('Error checking connection status: $e');
//       if (mounted) {
//         setState(() {
//           _connectionStatus = 'none';
//         });
//       }
//     }
//   }

//   Future<void> _loadMemberDetails() async {
//     setState(() {
//       _isLoading = true;
//       _errorMessage = null;
//     });

//     try {
//       final member = await _connectionService.getMemberDetail(widget.memberId);

//       // Load block status as well
//       final blockStatus = await _peerService.getBlockStatus(widget.memberId);

//       if (mounted) {
//         setState(() {
//           _member = member;
//           _isBlockedByMe = blockStatus?['is_blocked_by_me'] ?? false;
//           _isFollowing =
//               member.isFollowing ||
//               _followedMemberIds.contains(widget.memberId);
//           _isLoading = false;
//         });
//         // Check connection status after loading member
//         _checkConnectionStatus();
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

//   Future<void> _handleBlockUser() async {
//     if (_member == null) return;

//     final confirm = await showDialog<bool>(
//       context: context,
//       builder: (context) => AlertDialog(
//         title: const Text('Block User'),
//         content: Text(
//           'Are you sure you want to block ${_member!.displayName}? They will not be able to interact with you.',
//         ),
//         actions: [
//           TextButton(
//             onPressed: () => Navigator.pop(context, false),
//             child: const Text('Cancel'),
//           ),
//           TextButton(
//             onPressed: () => Navigator.pop(context, true),
//             style: TextButton.styleFrom(foregroundColor: AppColor.error),
//             child: const Text('Block'),
//           ),
//         ],
//       ),
//     );

//     if (confirm != true) return;

//     setState(() {
//       _isBlocking = true;
//     });

//     try {
//       final success = await _peerService.blockPeer(widget.memberId);
//       if (success) {
//         if (mounted) {
//           setState(() {
//             _isBlockedByMe = true;
//             _isBlocking = false;
//           });
//           ScaffoldMessenger.of(context).showSnackBar(
//             const SnackBar(content: Text('User blocked successfully')),
//           );
//         }
//       } else {
//         throw Exception('Failed to block user');
//       }
//     } catch (e) {
//       if (mounted) {
//         setState(() {
//           _isBlocking = false;
//         });
//         ScaffoldMessenger.of(context).showSnackBar(
//           SnackBar(content: Text(e.toString().replaceAll('Exception: ', ''))),
//         );
//       }
//     }
//   }

//   Future<void> _handleUnblockUser() async {
//     if (_member == null) return;

//     setState(() {
//       _isBlocking = true;
//     });

//     try {
//       final success = await _peerService.unblockPeer(widget.memberId);
//       if (success) {
//         if (mounted) {
//           setState(() {
//             _isBlockedByMe = false;
//             _isBlocking = false;
//           });
//           ScaffoldMessenger.of(context).showSnackBar(
//             const SnackBar(content: Text('User unblocked successfully')),
//           );
//         }
//       } else {
//         throw Exception('Failed to unblock user');
//       }
//     } catch (e) {
//       if (mounted) {
//         setState(() {
//           _isBlocking = false;
//         });
//         ScaffoldMessenger.of(context).showSnackBar(
//           SnackBar(content: Text(e.toString().replaceAll('Exception: ', ''))),
//         );
//       }
//     }
//   }

//   Future<void> _handleConnect() async {
//     if (_member == null) return;

//     // Restrict creating new connections for free_peer users.
//     await AccessControlService.refreshFromServerIfPossible();
//     if (AccessControlService.isFreePeer) {
//       // ignore: use_build_context_synchronously
//       showSubscriptionBottomSheet(context);
//       return;
//     }

//     // Prevent sending duplicate requests
//     if (_connectionStatus == 'pending' || _connectionStatus == 'connected') {
//       return;
//     }

//     setState(() {
//       _isConnecting = true;
//     });

//     try {
//       await _connectionService.sendConnectionRequest(widget.memberId);
//       if (mounted) {
//         setState(() {
//           _connectionStatus = 'pending';
//           _isConnecting = false;
//         });

//         // Re-check connection status to ensure it's properly set
//         await _checkConnectionStatus();

//         // Notify parent screen to refresh sent requests
//         if (widget.onConnectionStatusChanged != null) {
//           widget.onConnectionStatusChanged!();
//         }
//       }
//     } catch (e) {
//       if (mounted) {
//         setState(() {
//           _isConnecting = false;
//         });
//         // Error handled silently - no message shown
//       }
//     }
//   }

//   Future<void> _handleFollow() async {
//     if (_member == null || _isFollowing) return;

//     setState(() {
//       _isFollowing = true;
//     });

//     try {
//       final result = await _profileService.followUser(widget.memberId);
//       if (result['success'] != true) {
//         throw Exception(result['message'] ?? 'Failed to follow user');
//       }

//       _followedMemberIds.add(widget.memberId);
//       if (mounted) {
//         setState(() {
//           _isFollowing = true;
//         });
//       }
//     } catch (e) {
//       if (!mounted) return;
//       setState(() {
//         _isFollowing = false;
//       });
//       ScaffoldMessenger.of(context).showSnackBar(
//         SnackBar(
//           content: Text(e.toString().replaceAll('Exception: ', '')),
//           backgroundColor: AppColor.error,
//         ),
//       );
//     }
//   }

//   Future<void> _handleCancelRequest() async {
//     if (_member == null) return;

//     setState(() {
//       _isConnecting = true;
//     });

//     try {
//       // Cancel connection request - need to find the request ID first
//       // For now, use the member ID method (legacy)
//       await _connectionService.cancelConnectionRequestByMemberId(
//         widget.memberId,
//       );
//       if (mounted) {
//         setState(() {
//           _connectionStatus = 'none';
//           _isConnecting = false;
//         });

//         // Notify parent screen to refresh sent requests
//         if (widget.onConnectionStatusChanged != null) {
//           widget.onConnectionStatusChanged!();
//         }

//         // Also notify via Navigator result
//         Navigator.of(
//           context,
//         ).pop({'action': 'cancelled', 'memberId': widget.memberId});
//       }
//     } catch (e) {
//       if (mounted) {
//         setState(() {
//           _isConnecting = false;
//         });
//         // Error handled silently - no message shown
//       }
//     }
//   }

//   Future<void> _handleMessage() async {
//     // Only allow messaging if users are already connected
//     if (_connectionStatus != 'connected') {
//       if (!mounted) return;
//       ScaffoldMessenger.of(context).showSnackBar(
//         const SnackBar(
//           content: Text(
//             'You can message only your connections. Please connect first.',
//           ),
//           backgroundColor: AppColor.buttonbackgroundcolor,
//         ),
//       );
//       return;
//     }

//     try {
//       // Create or get existing chat with this member
//       final Chat chat = await _chatService.createOrGetChatWithUser(
//         widget.memberId,
//       );

//       if (!mounted) return;

//       // Open chat screen
//       await Navigator.of(
//         context,
//       ).push(MaterialPageRoute(builder: (context) => ChatScreen(chat: chat)));
//     } catch (e) {
//       if (!mounted) return;
//       ScaffoldMessenger.of(context).showSnackBar(
//         SnackBar(
//           content: Text(
//             'Unable to open chat. Please try again.',
//             style: AppTypography.bodySmall.copyWith(color: Colors.white),
//           ),
//           backgroundColor: AppColor.error,
//         ),
//       );
//     }
//   }

//   Future<void> _handleScheduleMeeting() async {
//     // Only allow scheduling if users are already connected
//     // if (_connectionStatus != 'heyy') {
//     //   if (!mounted) return;
//     //   ScaffoldMessenger.of(context).showSnackBar(
//     //     const SnackBar(
//     //       content: Text(
//     //         'You can schedule meetings only with your connections. Please connect first.',
//     //       ),
//     //       backgroundColor: AppColor.buttonbackgroundcolor,
//     //     ),
//     //   );
//     //   return;
//     // }

//     if (_member == null) return;

//     if (!mounted) return;
//     await showDialog(
//       context: context,
//       builder: (context) => ScheduleMeetingDialog(
//         peerId: widget.memberId,
//         peerName: _member!.displayName,
//         onMeetingScheduled: () {
//           // Refresh or handle after meeting is scheduled
//           if (mounted) {
//             ScaffoldMessenger.of(context).showSnackBar(
//               const SnackBar(content: Text('Meeting scheduled successfully!')),
//             );
//           }
//         },
//       ),
//     );
//   }

//   Future<void> _handleRemoveConnection() async {
//     if (_member == null) return;

//     // Show confirmation dialog
//     final confirm = await showDialog<bool>(
//       context: context,
//       barrierColor: Colors.black.withValues(alpha: 0.5),
//       builder: (context) => Dialog(
//         shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
//         child: Container(
//           padding: const EdgeInsets.all(24),
//           decoration: BoxDecoration(
//             color: Colors.white,
//             borderRadius: BorderRadius.circular(20),
//           ),
//           child: Column(
//             mainAxisSize: MainAxisSize.min,
//             children: [
//               // Icon
//               Container(
//                 width: 64,
//                 height: 64,
//                 decoration: BoxDecoration(
//                   color: AppColor.errorLight,
//                   shape: BoxShape.circle,
//                 ),
//                 child: Icon(
//                   Icons.person_remove_outlined,
//                   color: AppColor.error,
//                   size: 32,
//                 ),
//               ),
//               const SizedBox(height: 20),
//               // Title
//               Text(
//                 'Remove Connection',
//                 style: AppTypography.headingMedium.withColor(
//                   AppColor.textHeading,
//                 ),
//                 textAlign: TextAlign.center,
//               ),
//               const SizedBox(height: 12),
//               // Content
//               Text(
//                 'Are you sure you want to remove ${_member!.displayName} from your connections?',
//                 style: AppTypography.button.regular.withColor(
//                   AppColor.textSecondary,
//                 ),
//                 textAlign: TextAlign.center,
//               ),
//               const SizedBox(height: 24),
//               // Buttons
//               Row(
//                 children: [
//                   Expanded(
//                     child: OutlinedButton(
//                       onPressed: () => Navigator.of(context).pop(false),
//                       style: OutlinedButton.styleFrom(
//                         padding: const EdgeInsets.symmetric(vertical: 14),
//                         side: BorderSide(
//                           color: AppColor.borderMedium,
//                           width: 1.5,
//                         ),
//                         shape: RoundedRectangleBorder(
//                           borderRadius: BorderRadius.circular(12),
//                         ),
//                       ),
//                       child: Text(
//                         'Cancel',
//                         style: AppTypography.button.withColor(
//                           AppColor.textSecondary,
//                         ),
//                       ),
//                     ),
//                   ),
//                   const SizedBox(width: 12),
//                   Expanded(
//                     child: ElevatedButton(
//                       onPressed: () => Navigator.of(context).pop(true),
//                       style: ElevatedButton.styleFrom(
//                         backgroundColor: AppColor.error,
//                         padding: const EdgeInsets.symmetric(vertical: 14),
//                         elevation: 0,
//                         shape: RoundedRectangleBorder(
//                           borderRadius: BorderRadius.circular(12),
//                         ),
//                       ),
//                       child: Text(
//                         'Remove',
//                         style: AppTypography.button.withColor(Colors.white),
//                       ),
//                     ),
//                   ),
//                 ],
//               ),
//             ],
//           ),
//         ),
//       ),
//     );

//     if (confirm != true) return;

//     // Show loading indicator
//     showDialog(
//       // ignore: use_build_context_synchronously
//       context: context,
//       barrierDismissible: false,
//       barrierColor: Colors.black.withValues(alpha: 0.3),
//       builder: (context) => Dialog(
//         backgroundColor: Colors.transparent,
//         elevation: 0,
//         child: Container(
//           padding: const EdgeInsets.all(24),
//           decoration: BoxDecoration(
//             color: Colors.white,
//             borderRadius: BorderRadius.circular(20),
//           ),
//           child: Column(
//             mainAxisSize: MainAxisSize.min,
//             children: [
//               CircularProgressIndicator(
//                 valueColor: AlwaysStoppedAnimation<Color>(
//                   AppColor.buttonbackgroundcolor,
//                 ),
//                 strokeWidth: 3,
//               ),
//               const SizedBox(height: 16),
//               Text(
//                 'Processing...',
//                 style: AppTypography.button.medium.withColor(
//                   AppColor.textSecondary,
//                 ),
//               ),
//             ],
//           ),
//         ),
//       ),
//     );

//     try {
//       // Delete the connection
//       await _connectionService.deleteConnection(widget.memberId);

//       if (!mounted) return;

//       // Update connection status
//       setState(() {
//         _connectionStatus = 'none';
//       });

//       // Close loading dialog
//       Navigator.of(context).pop();

//       // Notify parent screen to refresh connections
//       if (widget.onConnectionStatusChanged != null) {
//         widget.onConnectionStatusChanged!();
//       }

//       // Show success message
//       ScaffoldMessenger.of(context).showSnackBar(
//         SnackBar(
//           content: Text(
//             'Connection with ${_member!.displayName} has been removed',
//           ),
//           backgroundColor: AppColor.success,
//           duration: const Duration(seconds: 2),
//         ),
//       );

//       // Navigate back after a short delay
//       Future.delayed(const Duration(milliseconds: 500), () {
//         if (mounted) {
//           Navigator.of(context).pop();
//         }
//       });
//     } catch (e) {
//       if (!mounted) return;

//       // Close loading dialog
//       Navigator.of(context).pop();

//       // Show error message
//       ScaffoldMessenger.of(context).showSnackBar(
//         SnackBar(
//           content: Text(
//             'Failed to remove connection: ${e.toString().replaceAll('Exception: ', '')}',
//           ),
//           backgroundColor: AppColor.error,
//           duration: const Duration(seconds: 3),
//         ),
//       );
//     }
//   }

//   /// Mask email for privacy (e.g., mohit*****@gmail.com)
//   String _maskEmail(String email) {
//     if (email.isEmpty) return email;
//     final parts = email.split('@');
//     if (parts.length != 2) return email;

//     final username = parts[0];
//     final domain = parts[1];

//     if (username.length <= 2) {
//       return '${username[0]}*****@$domain';
//     }

//     final visibleChars = username.substring(0, 2);
//     return '$visibleChars*****@$domain';
//   }

//   /// Mask phone for privacy (e.g., 90******12)
//   String _maskPhone(String phone) {
//     if (phone.isEmpty || phone.length < 4) return phone;

//     if (phone.length <= 4) {
//       return '${phone[0]}******${phone.substring(phone.length - 1)}';
//     }

//     final firstTwo = phone.substring(0, 2);
//     final lastTwo = phone.substring(phone.length - 2);
//     return '$firstTwo******$lastTwo';
//   }

//   @override
//   Widget build(BuildContext context) {
//     final width = MediaQuery.of(context).size.width;
//     double scaleFor(double base) => base * (width / 375).clamp(0.85, 1.3);

//     return Scaffold(
//       backgroundColor: Colors.white,
//       appBar: SharedAppBar(
//         title: Text(_member?.displayName ?? 'Member Profile'),
//         actions: [
//           // Show menu button only when connected
//           if (_connectionStatus == 'connected')
//             PopupMenuButton<String>(
//               icon: const Icon(Icons.more_vert, color: Colors.black),
//               shape: RoundedRectangleBorder(
//                 borderRadius: BorderRadius.circular(12),
//               ),
//               onSelected: (value) {
//                 if (value == 'remove') {
//                   _handleRemoveConnection();
//                 } else if (value == 'block') {
//                   _handleBlockUser();
//                 } else if (value == 'unblock') {
//                   _handleUnblockUser();
//                 }
//               },
//               itemBuilder: (BuildContext context) => [
//                 PopupMenuItem<String>(
//                   value: 'remove',
//                   child: Row(
//                     children: [
//                       Icon(
//                         Icons.person_remove_outlined,
//                         size: 20,
//                         color: AppColor.error,
//                       ),
//                       const SizedBox(width: 12),
//                       Text(
//                         'Remove Connection',
//                         style: AppTypography.body.medium.withColor(
//                           AppColor.error,
//                         ),
//                       ),
//                     ],
//                   ),
//                 ),
//                 PopupMenuItem<String>(
//                   value: _isBlockedByMe ? 'unblock' : 'block',
//                   child: Row(
//                     children: [
//                       Icon(
//                         _isBlockedByMe ? Icons.lock_open : Icons.block,
//                         size: 20,
//                         color: AppColor.error,
//                       ),
//                       const SizedBox(width: 12),
//                       Text(
//                         _isBlockedByMe ? 'Unblock User' : 'Block User',
//                         style: AppTypography.body.medium.withColor(
//                           AppColor.error,
//                         ),
//                       ),
//                     ],
//                   ),
//                 ),
//               ],
//             ),
//         ],
//       ),
//       body: _isLoading
//           ? _buildShimmer(scaleFor)
//           : _errorMessage != null
//           ? _buildErrorState()
//           : _member == null
//           ? _buildEmptyState()
//           : _buildProfileContent(scaleFor),
//     );
//   }

//   Widget _buildShimmer(double Function(double) scaleFor) {
//     return SingleChildScrollView(
//       padding: EdgeInsets.all(scaleFor(16)),
//       child: Column(
//         children: [
//           // Profile header shimmer
//           Center(
//             child: Column(
//               children: [
//                 ShimmerContainer(
//                   width: scaleFor(100),
//                   height: scaleFor(100),
//                   borderRadius: scaleFor(50),
//                 ),
//                 SizedBox(height: scaleFor(16)),
//                 ShimmerContainer(
//                   width: scaleFor(200),
//                   height: scaleFor(24),
//                   borderRadius: scaleFor(12),
//                 ),
//                 SizedBox(height: scaleFor(8)),
//                 ShimmerContainer(
//                   width: scaleFor(150),
//                   height: scaleFor(16),
//                   borderRadius: scaleFor(8),
//                 ),
//               ],
//             ),
//           ),
//           SizedBox(height: scaleFor(24)),
//           // Button shimmer
//           ShimmerContainer(
//             width: double.infinity,
//             height: scaleFor(48),
//             borderRadius: scaleFor(12),
//           ),
//           SizedBox(height: scaleFor(24)),
//           // Info cards shimmer
//           for (int i = 0; i < 3; i++) ...[
//             ShimmerContainer(
//               width: double.infinity,
//               height: scaleFor(80),
//               borderRadius: scaleFor(12),
//             ),
//             SizedBox(height: scaleFor(12)),
//           ],
//         ],
//       ),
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
//               _errorMessage ?? 'Error loading profile',
//               style: AppTypography.bodySmall.copyWith(
//                 color: Colors.grey.shade600,
//               ),
//               textAlign: TextAlign.center,
//             ),
//             const SizedBox(height: 16),
//             ElevatedButton(
//               onPressed: _loadMemberDetails,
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
//     return const Center(child: Text('No profile data available'));
//   }

//   Widget _buildProfileContent(double Function(double) scaleFor) {
//     final member = _member!;
//     final isNetworkImage =
//         member.profilePhotoUrl != null &&
//         (member.profilePhotoUrl!.startsWith('http://') ||
//             member.profilePhotoUrl!.startsWith('https://'));
//     final hasCoverImage =
//         member.coverPhotoUrl != null &&
//         member.coverPhotoUrl!.isNotEmpty &&
//         (member.coverPhotoUrl!.startsWith('http://') ||
//             member.coverPhotoUrl!.startsWith('https://'));

//     return Column(
//       mainAxisSize: MainAxisSize.min,
//       children: [
//         // Cover Image Section - Always use cover image design
//         Stack(
//           clipBehavior: Clip.none,
//           children: [
//             // Cover Image or Gradient Background (always show cover image design)
//             Container(
//               width: double.infinity,
//               color: Colors.grey.shade100,
//               alignment: Alignment.topCenter,
//               child: hasCoverImage
//                   ? Image.network(
//                       member.coverPhotoUrl!,
//                       fit: BoxFit
//                           .fitWidth, // Fit width, height adjusts to actual image aspect ratio
//                       width: double.infinity,
//                       alignment: Alignment.topCenter,
//                       isAntiAlias: true,
//                       filterQuality: FilterQuality.high,
//                       errorBuilder: (context, error, stackTrace) {
//                         // Fallback to gradient if image fails to load
//                         return Container(
//                           width: double.infinity,
//                           height: scaleFor(200),
//                           decoration: BoxDecoration(
//                             gradient: LinearGradient(
//                               begin: Alignment.topLeft,
//                               end: Alignment.bottomRight,
//                               colors: [
//                                 AppColor.primaryUltraLight,
//                                 AppColor.primaryUltraLight.withValues(
//                                   alpha: 0.8,
//                                 ),
//                                 Colors.white.withValues(alpha: 0.5),
//                               ],
//                             ),
//                           ),
//                         );
//                       },
//                       loadingBuilder: (context, child, loadingProgress) {
//                         if (loadingProgress == null) return child;
//                         return Container(
//                           width: double.infinity,
//                           height: scaleFor(200),
//                           color: Colors.grey.shade200,
//                           child: Center(
//                             child: CircularProgressIndicator(
//                               value: loadingProgress.expectedTotalBytes != null
//                                   ? loadingProgress.cumulativeBytesLoaded /
//                                         loadingProgress.expectedTotalBytes!
//                                   : null,
//                             ),
//                           ),
//                         );
//                       },
//                     )
//                   : Container(
//                       // Gradient background when no cover image
//                       width: double.infinity,
//                       height: scaleFor(200),
//                       decoration: BoxDecoration(
//                         gradient: LinearGradient(
//                           begin: Alignment.topLeft,
//                           end: Alignment.bottomRight,
//                           colors: [
//                             AppColor.primaryUltraLight,
//                             AppColor.primaryUltraLight.withValues(alpha: 0.8),
//                             Colors.white.withValues(alpha: 0.5),
//                           ],
//                         ),
//                       ),
//                     ),
//             ),
//             // Gradient Overlay (subtle)
//             Positioned.fill(
//               child: Container(
//                 decoration: BoxDecoration(
//                   gradient: LinearGradient(
//                     begin: Alignment.topCenter,
//                     end: Alignment.bottomCenter,
//                     colors: [
//                       Colors.transparent,
//                       Colors.black.withValues(alpha: 0.15),
//                     ],
//                   ),
//                 ),
//               ),
//             ),
//             // Profile Picture - Positioned on LEFT side, half inside cover image (always)
//             Positioned(
//               bottom: -scaleFor(
//                 45,
//               ), // Position center at bottom edge (radius = 45, so -45 puts center at bottom)
//               left: scaleFor(20),
//               child: _buildProfilePicture(member, isNetworkImage, scaleFor),
//             ),
//           ],
//         ),

//         // Main Information Card with Optimized Design
//         Expanded(
//           child: Container(
//             width: double.infinity,
//             margin: EdgeInsets.only(
//               top: scaleFor(
//                 50,
//               ), // Always add space for profile picture extending below cover
//             ),
//             decoration: BoxDecoration(
//               color: Colors.white,
//               borderRadius: BorderRadius.only(
//                 topLeft: Radius.circular(scaleFor(24)),
//                 topRight: Radius.circular(scaleFor(24)),
//               ),
//               boxShadow: [
//                 BoxShadow(
//                   color: Colors.black.withValues(alpha: 0.05),
//                   blurRadius: 10,
//                   offset: const Offset(0, -2),
//                 ),
//               ],
//             ),
//             child: SingleChildScrollView(
//               padding: EdgeInsets.symmetric(
//                 horizontal: scaleFor(20),
//                 vertical: scaleFor(16),
//               ),
//               child: Column(
//                 crossAxisAlignment: CrossAxisAlignment.start,
//                 children: [
//                   // Name Row
//                   _buildInfoRow(
//                     icon: Icons.person_outline,
//                     label: '', // No label
//                     value: member.displayName,
//                     scaleFor: scaleFor,
//                     showDivider: true,
//                   ),

//                   // Company Name Row
//                   if (member.companyName != null &&
//                       member.companyName!.isNotEmpty) ...[
//                     _buildInfoRow(
//                       icon: Icons.business_outlined,
//                       label: '', // No label
//                       value: member.companyName!,
//                       scaleFor: scaleFor,
//                       showDivider:
//                           (member.designation != null &&
//                               member.designation!.isNotEmpty) ||
//                           (member.businessType != null &&
//                               member.businessType!.isNotEmpty),
//                     ),
//                   ],

//                   // Designation Row (with company name if available)
//                   if (member.designation != null &&
//                       member.designation!.isNotEmpty) ...[
//                     _buildInfoRow(
//                       icon: Icons.work_outline,
//                       label: '', // No label
//                       value:
//                           member.companyName != null &&
//                               member.companyName!.isNotEmpty
//                           ? '${member.designation} at ${member.companyName}'
//                           : member.designation!,
//                       scaleFor: scaleFor,
//                       showDivider:
//                           (member.businessType != null &&
//                               member.businessType!.isNotEmpty) ||
//                           (member.email != null && member.email!.isNotEmpty) ||
//                           (member.phone != null && member.phone!.isNotEmpty) ||
//                           member.city != null ||
//                           (member.bio != null && member.bio!.isNotEmpty),
//                     ),
//                   ],

//                   // Business Type Row
//                   if (member.businessType != null &&
//                       member.businessType!.isNotEmpty) ...[
//                     _buildInfoRow(
//                       icon: Icons.business,
//                       label: '', // No label
//                       value: member.businessType!,
//                       scaleFor: scaleFor,
//                       showDivider:
//                           (member.email != null && member.email!.isNotEmpty) ||
//                           (member.phone != null && member.phone!.isNotEmpty) ||
//                           member.city != null ||
//                           (member.bio != null && member.bio!.isNotEmpty),
//                     ),
//                   ],

//                   // Email Row (with privacy masking)
//                   if (member.email != null && member.email!.isNotEmpty)
//                     _buildInfoRow(
//                       icon: Icons.email_outlined,
//                       label: '', // No label
//                       value: _connectionStatus == 'connected'
//                           ? member.email!
//                           : _maskEmail(member.email!),
//                       scaleFor: scaleFor,
//                       showDivider:
//                           (member.phone != null && member.phone!.isNotEmpty) ||
//                           member.city != null ||
//                           (member.bio != null && member.bio!.isNotEmpty),
//                     ),

//                   // Phone Row (with privacy masking)
//                   if (member.phone != null && member.phone!.isNotEmpty)
//                     _buildInfoRow(
//                       icon: Icons.phone_outlined,
//                       label: '', // No label
//                       value: _connectionStatus == 'connected'
//                           ? member.phone!
//                           : _maskPhone(member.phone!),
//                       scaleFor: scaleFor,
//                       showDivider:
//                           member.city != null ||
//                           (member.bio != null && member.bio!.isNotEmpty),
//                     ),

//                   // City Row
//                   if (member.city != null)
//                     _buildInfoRow(
//                       icon: Icons.location_city_outlined,
//                       label: '', // No label
//                       value: (member.city as CityModel).name,
//                       scaleFor: scaleFor,
//                       showDivider: member.bio != null && member.bio!.isNotEmpty,
//                     ),

//                   // Bio Row with Expandable Text
//                   if (member.bio != null && member.bio!.isNotEmpty) ...[
//                     Column(
//                       crossAxisAlignment: CrossAxisAlignment.start,
//                       children: [
//                         Row(
//                           crossAxisAlignment: CrossAxisAlignment.start,
//                           children: [
//                             Container(
//                               padding: EdgeInsets.all(scaleFor(6)),
//                               decoration: BoxDecoration(
//                                 color: AppColor.primaryUltraLight,
//                                 borderRadius: BorderRadius.circular(
//                                   scaleFor(8),
//                                 ),
//                               ),
//                               child: Icon(
//                                 Icons.description_outlined,
//                                 size: scaleFor(18),
//                                 color: AppColor.primary,
//                               ),
//                             ),
//                             SizedBox(width: scaleFor(12)),
//                             Expanded(
//                               child: ExpandableText(
//                                 member.bio!,
//                                 expandedLines: 2,
//                                 style: AppTypography.body.withColor(
//                                   Colors.black87,
//                                 ),
//                                 scaleFactorForButton: scaleFor(1),
//                               ),
//                             ),
//                           ],
//                         ),
//                         SizedBox(height: scaleFor(12)),
//                         Divider(
//                           height: 1,
//                           thickness: 1,
//                           color: Colors.grey.shade300,
//                         ),
//                         SizedBox(height: scaleFor(12)),
//                       ],
//                     ),
//                   ],

//                   // Professional Experience Section
//                   if (member.experienceYears != null ||
//                       (member.experienceSummary != null &&
//                           member.experienceSummary!.isNotEmpty)) ...[
//                     _buildSectionHeader('Professional Experience', scaleFor),
//                     if (member.experienceYears != null)
//                       _buildInfoRow(
//                         icon: Icons.history_outlined,
//                         label: '',
//                         value: '${member.experienceYears} Years of Experience',
//                         scaleFor: scaleFor,
//                       ),
//                     if (member.experienceSummary != null &&
//                         member.experienceSummary!.isNotEmpty)
//                       _buildBulletRow(
//                         member.experienceSummary!,
//                         Icons.info_outline,
//                         scaleFor,
//                       ),
//                     const SizedBox(height: 16),
//                     Divider(
//                       height: 1,
//                       thickness: 1,
//                       color: Colors.grey.shade300,
//                     ),
//                     const SizedBox(height: 16),
//                   ],

//                   // Circles Section
//                   if (member.joinedCircles.isNotEmpty) ...[
//                     _buildSectionHeader('Joined Circles', scaleFor),
//                     ...member.joinedCircles.map(
//                       (circle) => _buildCircleRow(circle, scaleFor),
//                     ),
//                     const SizedBox(height: 16),
//                     Divider(
//                       height: 1,
//                       thickness: 1,
//                       color: Colors.grey.shade300,
//                     ),
//                     const SizedBox(height: 16),
//                   ],

//                   // Network & Badges Section
//                   if (member.connectionsCount > 0 ||
//                       member.medalRank != null) ...[
//                     _buildSectionHeader('Network & Badges', scaleFor),
//                     if (member.connectionsCount > 0)
//                       _buildInfoRow(
//                         icon: Icons.people_outline,
//                         label: '',
//                         value: '${member.connectionsCount} Connections',
//                         scaleFor: scaleFor,
//                       ),
//                     if (member.medalRank != null &&
//                         member.medalRank!.isNotEmpty)
//                       _buildInfoRow(
//                         icon: Icons.workspace_premium_outlined,
//                         label: '',
//                         value: '${member.medalRank} Rank',
//                         scaleFor: scaleFor,
//                       ),
//                     const SizedBox(height: 16),
//                     Divider(
//                       height: 1,
//                       thickness: 1,
//                       color: Colors.grey.shade300,
//                     ),
//                     const SizedBox(height: 16),
//                   ],

//                   // Membership Details Section
//                   if (member.membershipStatus != 'free_peer' &&
//                       (member.membershipStartsAt != null ||
//                           member.membershipEndsAt != null)) ...[
//                     _buildSectionHeader('Membership Details', scaleFor),
//                     if (member.membershipStartsAt != null)
//                       _buildInfoRow(
//                         icon: Icons.calendar_today_outlined,
//                         label: '',
//                         value:
//                             'Joined: ${_formatDate(member.membershipStartsAt!)}',
//                         scaleFor: scaleFor,
//                       ),
//                     if (member.membershipEndsAt != null)
//                       _buildInfoRow(
//                         icon: Icons.event_busy_outlined,
//                         label: '',
//                         value:
//                             'Expires: ${_formatDate(member.membershipEndsAt!)}',
//                         scaleFor: scaleFor,
//                       ),
//                     const SizedBox(height: 16),
//                     Divider(
//                       height: 1,
//                       thickness: 1,
//                       color: Colors.grey.shade300,
//                     ),
//                     const SizedBox(height: 16),
//                   ],

//                   // Skills & Keywords Section
//                   if (member.skills.isNotEmpty ||
//                       member.businessKeywords.isNotEmpty) ...[
//                     _buildSectionHeader('Skills & Keywords', scaleFor),
//                     _buildChipList(
//                       [...member.skills, ...member.businessKeywords],
//                       AppColor.primary,
//                       scaleFor,
//                     ),
//                     const SizedBox(height: 16),
//                     Divider(
//                       height: 1,
//                       thickness: 1,
//                       color: Colors.grey.shade300,
//                     ),
//                     const SizedBox(height: 16),
//                   ],

//                   // Goals & Achievements Section
//                   if (member.goals.isNotEmpty) ...[
//                     _buildSectionHeader('Future Goals', scaleFor),
//                     ...member.goals.map(
//                       (goal) => _buildBulletRow(
//                         goal,
//                         Icons.auto_awesome_outlined,
//                         scaleFor,
//                       ),
//                     ),
//                     const SizedBox(height: 16),
//                   ],
//                   if (member.achievements.isNotEmpty) ...[
//                     _buildSectionHeader('Achievements', scaleFor),
//                     ...member.achievements.map(
//                       (ach) => _buildBulletRow(
//                         ach,
//                         Icons.emoji_events_outlined,
//                         scaleFor,
//                       ),
//                     ),
//                     const SizedBox(height: 16),
//                   ],
//                   if (member.goals.isNotEmpty ||
//                       member.achievements.isNotEmpty) ...[
//                     Divider(
//                       height: 1,
//                       thickness: 1,
//                       color: Colors.grey.shade300,
//                     ),
//                     const SizedBox(height: 16),
//                   ],

//                   // Stats Section
//                   _buildSectionHeader('Stats', scaleFor),
//                   _buildInfoRow(
//                     icon: Icons.people_outline,
//                     label: '',
//                     value: '${member.connectionsCount} Connections',
//                     scaleFor: scaleFor,
//                   ),
//                   _buildInfoRow(
//                     icon: Icons.person_add_outlined,
//                     label: '',
//                     value: '${member.followersCount} Followers',
//                     scaleFor: scaleFor,
//                   ),
//                   _buildInfoRow(
//                     icon: Icons.event_available_outlined,
//                     label: '',
//                     value: '${member.meetingsDoneCount} Meetings Done',
//                     scaleFor: scaleFor,
//                   ),
//                   const SizedBox(height: 16),
//                   Divider(height: 1, thickness: 1, color: Colors.grey.shade300),
//                   const SizedBox(height: 16),

//                   // Awards & Rewards Section
//                   if (member.awards.isNotEmpty) ...[
//                     _buildSectionHeader('Awards Won', scaleFor),
//                     ...member.awards.map(
//                       (award) => _buildBulletRow(
//                         award,
//                         Icons.military_tech_outlined,
//                         scaleFor,
//                       ),
//                     ),
//                     const SizedBox(height: 16),
//                   ],
//                   if (member.rewards.isNotEmpty) ...[
//                     _buildSectionHeader('Rewards Earned', scaleFor),
//                     ...member.rewards.map(
//                       (reward) => _buildBulletRow(
//                         reward,
//                         Icons.redeem_outlined,
//                         scaleFor,
//                       ),
//                     ),
//                     const SizedBox(height: 16),
//                   ],
//                   if (member.awards.isNotEmpty ||
//                       member.rewards.isNotEmpty) ...[
//                     Divider(
//                       height: 1,
//                       thickness: 1,
//                       color: Colors.grey.shade300,
//                     ),
//                     const SizedBox(height: 16),
//                   ],

//                   // Interests Section
//                   if (member.interests.isNotEmpty) ...[
//                     _buildSectionHeader('Interests', scaleFor),
//                     _buildChipList(member.interests, Colors.blue, scaleFor),
//                     const SizedBox(height: 16),
//                     Divider(
//                       height: 1,
//                       thickness: 1,
//                       color: Colors.grey.shade300,
//                     ),
//                     const SizedBox(height: 16),
//                   ],

//                   // Social Media Links Section
//                   if (member.socialLinks != null &&
//                       _hasAnySocialLink(member.socialLinks)) ...[
//                     SizedBox(height: scaleFor(8)),
//                     Text(
//                       'Social Media',
//                       style: AppTypography.titleSmall.bold.withColor(
//                         Colors.grey.shade900,
//                       ),
//                     ),
//                     SizedBox(height: scaleFor(12)),
//                     _buildSocialLinks(member.socialLinks!, scaleFor),
//                     SizedBox(height: scaleFor(14)),
//                   ],

//                   SizedBox(height: scaleFor(20)),

//                   // Connect / Message + Follow row, then meeting button below
//                   Row(
//                     children: [
//                       Expanded(
//                         child: _connectionStatus == 'connected'
//                             ? Container(
//                                 decoration: BoxDecoration(
//                                   borderRadius: BorderRadius.circular(
//                                     scaleFor(12),
//                                   ),
//                                   boxShadow: [
//                                     BoxShadow(
//                                       color: AppColor.buttonbackgroundcolor
//                                           .withValues(alpha: 0.3),
//                                       blurRadius: 10,
//                                       offset: const Offset(0, 3),
//                                     ),
//                                   ],
//                                 ),
//                                 child: ElevatedButton(
//                                   style: ElevatedButton.styleFrom(
//                                     backgroundColor:
//                                         AppColor.buttonbackgroundcolor,
//                                     padding: EdgeInsets.symmetric(
//                                       vertical: scaleFor(14),
//                                     ),
//                                     shape: RoundedRectangleBorder(
//                                       borderRadius: BorderRadius.circular(
//                                         scaleFor(12),
//                                       ),
//                                     ),
//                                     elevation: 0,
//                                   ),
//                                   onPressed: _handleMessage,
//                                   child: Row(
//                                     mainAxisAlignment: MainAxisAlignment.center,
//                                     mainAxisSize: MainAxisSize.min,
//                                     children: [
//                                       Icon(
//                                         Icons.chat_bubble_outline,
//                                         size: scaleFor(18),
//                                         color: Colors.white,
//                                       ),
//                                       SizedBox(width: scaleFor(8)),
//                                       Text(
//                                         'Message',
//                                         style: AppTypography.button.withColor(
//                                           Colors.white,
//                                         ),
//                                       ),
//                                     ],
//                                   ),
//                                 ),
//                               )
//                             : Container(
//                                 decoration: BoxDecoration(
//                                   borderRadius: BorderRadius.circular(
//                                     scaleFor(12),
//                                   ),
//                                   boxShadow: [
//                                     BoxShadow(
//                                       color:
//                                           (_connectionStatus == 'pending'
//                                                   ? Colors.grey.shade400
//                                                   : AppColor
//                                                         .buttonbackgroundcolor)
//                                               .withValues(alpha: 0.3),
//                                       blurRadius: 10,
//                                       offset: const Offset(0, 3),
//                                     ),
//                                   ],
//                                 ),
//                                 child: ElevatedButton(
//                                   style: ElevatedButton.styleFrom(
//                                     backgroundColor:
//                                         _connectionStatus == 'pending'
//                                         ? Colors.grey.shade400
//                                         : AppColor.buttonbackgroundcolor,
//                                     padding: EdgeInsets.symmetric(
//                                       vertical: scaleFor(14),
//                                     ),
//                                     shape: RoundedRectangleBorder(
//                                       borderRadius: BorderRadius.circular(
//                                         scaleFor(12),
//                                       ),
//                                     ),
//                                     elevation: 0,
//                                   ),
//                                   onPressed: _isConnecting
//                                       ? null
//                                       : _connectionStatus == 'pending'
//                                       ? _handleCancelRequest
//                                       : _handleConnect,
//                                   child: _isConnecting
//                                       ? SizedBox(
//                                           height: scaleFor(18),
//                                           width: scaleFor(18),
//                                           child: CircularProgressIndicator(
//                                             strokeWidth: 2.5,
//                                             valueColor:
//                                                 AlwaysStoppedAnimation<Color>(
//                                                   Colors.white,
//                                                 ),
//                                           ),
//                                         )
//                                       : Text(
//                                           _connectionStatus == 'pending'
//                                               ? 'Cancel Request'
//                                               : 'Connect',
//                                           style: AppTypography.button.withColor(
//                                             Colors.white,
//                                           ),
//                                         ),
//                                 ),
//                               ),
//                       ),
//                       SizedBox(width: scaleFor(12)),
//                       Expanded(
//                         child: Container(
//                           decoration: BoxDecoration(
//                             borderRadius: BorderRadius.circular(scaleFor(12)),
//                             boxShadow: [
//                               BoxShadow(
//                                 color: AppColor.primary.withValues(alpha: 0.12),
//                                 blurRadius: 10,
//                                 offset: const Offset(0, 3),
//                               ),
//                             ],
//                           ),
//                           child: OutlinedButton(
//                             style: OutlinedButton.styleFrom(
//                               padding: EdgeInsets.symmetric(
//                                 vertical: scaleFor(14),
//                               ),
//                               side: BorderSide(
//                                 color: _isFollowing
//                                     ? AppColor.primary.withValues(alpha: 0.35)
//                                     : AppColor.primary,
//                                 width: 1.5,
//                               ),
//                               shape: RoundedRectangleBorder(
//                                 borderRadius: BorderRadius.circular(
//                                   scaleFor(12),
//                                 ),
//                               ),
//                               foregroundColor: AppColor.primary,
//                             ),
//                             onPressed: _isFollowing ? null : _handleFollow,
//                             child: Row(
//                               mainAxisAlignment: MainAxisAlignment.center,
//                               mainAxisSize: MainAxisSize.min,
//                               children: [
//                                 Icon(
//                                   _isFollowing
//                                       ? Icons.done_all
//                                       : Icons.person_add_alt_1,
//                                   size: scaleFor(18),
//                                   color: AppColor.primary,
//                                 ),
//                                 SizedBox(width: scaleFor(8)),
//                                 Text(
//                                   _isFollowing ? 'Following' : 'Follow',
//                                   style: AppTypography.button.withColor(
//                                     AppColor.primary,
//                                   ),
//                                 ),
//                               ],
//                             ),
//                           ),
//                         ),
//                       ),
//                     ],
//                   ),
//                   SizedBox(height: scaleFor(12)),
//                   Container(
//                     width: double.infinity,
//                     decoration: BoxDecoration(
//                       borderRadius: BorderRadius.circular(scaleFor(12)),
//                       boxShadow: [
//                         BoxShadow(
//                           color: AppColor.primary.withValues(alpha: 0.3),
//                           blurRadius: 10,
//                           offset: const Offset(0, 3),
//                         ),
//                       ],
//                     ),
//                     child: ElevatedButton(
//                       style: ElevatedButton.styleFrom(
//                         backgroundColor: AppColor.primary,
//                         padding: EdgeInsets.symmetric(vertical: scaleFor(14)),
//                         shape: RoundedRectangleBorder(
//                           borderRadius: BorderRadius.circular(scaleFor(12)),
//                         ),
//                         elevation: 0,
//                       ),
//                       onPressed: _handleScheduleMeeting,
//                       child: Row(
//                         mainAxisAlignment: MainAxisAlignment.center,
//                         mainAxisSize: MainAxisSize.min,
//                         children: [
//                           Icon(
//                             Icons.calendar_today,
//                             size: scaleFor(18),
//                             color: Colors.white,
//                           ),
//                           SizedBox(width: scaleFor(8)),
//                           Text(
//                             'Schedule Meeting',
//                             style: AppTypography.button.withColor(Colors.white),
//                           ),
//                         ],
//                       ),
//                     ),
//                   ),
//                   const SizedBox(height: 12),
//                   // Block/Unblock User Button (for non-connected users)
//                   if (_connectionStatus != 'connected')
//                     Container(
//                       width: double.infinity,
//                       decoration: BoxDecoration(
//                         borderRadius: BorderRadius.circular(scaleFor(12)),
//                         // boxShadow: [
//                         //   BoxShadow(
//                         //     color: AppColor.error.withValues(alpha: 0.2),
//                         //     blurRadius: 10,
//                         //     offset: const Offset(0, 3),
//                         //   ),
//                         // ],
//                       ),
//                       child: OutlinedButton(
//                         style: OutlinedButton.styleFrom(
//                           padding: EdgeInsets.symmetric(vertical: scaleFor(14)),
//                           side: BorderSide(color: AppColor.error, width: 1.5),
//                           shape: RoundedRectangleBorder(
//                             borderRadius: BorderRadius.circular(scaleFor(12)),
//                           ),
//                         ),
//                         onPressed: _isBlocking
//                             ? null
//                             : _isBlockedByMe
//                             ? _handleUnblockUser
//                             : _handleBlockUser,
//                         child: _isBlocking
//                             ? SizedBox(
//                                 height: scaleFor(18),
//                                 width: scaleFor(18),
//                                 child: CircularProgressIndicator(
//                                   strokeWidth: 2,
//                                   valueColor: AlwaysStoppedAnimation<Color>(
//                                     AppColor.error,
//                                   ),
//                                 ),
//                               )
//                             : Row(
//                                 mainAxisAlignment: MainAxisAlignment.center,
//                                 children: [
//                                   Icon(
//                                     _isBlockedByMe
//                                         ? Icons.lock_open
//                                         : Icons.block,
//                                     size: scaleFor(18),
//                                     color: AppColor.error,
//                                   ),
//                                   SizedBox(width: scaleFor(8)),
//                                   Text(
//                                     _isBlockedByMe ? 'Unblock' : 'Block User',
//                                     style: AppTypography.button.withColor(
//                                       AppColor.error,
//                                     ),
//                                   ),
//                                 ],
//                               ),
//                       ),
//                     ),
//                   SizedBox(height: scaleFor(12)),
//                 ],
//               ),
//             ),
//           ),
//         ),
//       ],
//     );
//   }

//   Widget _buildProfilePicture(
//     MemberDetail member,
//     bool isNetworkImage,
//     double Function(double) scaleFor,
//   ) {
//     final profileImageUrl = member.profilePhotoUrl ?? defaultUserImage;

//     return GestureDetector(
//       onTap: () {
//         // Open full screen image viewer when profile picture is clicked
//         Navigator.push(
//           context,
//           MaterialPageRoute(
//             builder: (context) => FullScreenImageViewer(
//               imageUrl: profileImageUrl,
//               heroTag: 'profile_detail_${widget.memberId}',
//               isNetworkImage: isNetworkImage && member.profilePhotoUrl != null,
//             ),
//           ),
//         );
//       },
//       child: Hero(
//         tag: 'profile_detail_${widget.memberId}',
//         child: Container(
//           decoration: BoxDecoration(
//             shape: BoxShape.circle,
//             border: Border.all(
//               color: Colors.white,
//               width: 3, // Reduced border width
//             ),
//             boxShadow: [
//               BoxShadow(
//                 color: Colors.black.withValues(alpha: 0.15),
//                 blurRadius: 10, // Reduced shadow
//                 offset: const Offset(0, 3), // Reduced offset
//               ),
//             ],
//           ),
//           child: UserStatusAvatar(
//             userId: widget.memberId,
//             avatarUrl: member.profilePhotoUrl ?? defaultUserImage,
//             userName: member.displayName,
//             size: scaleFor(45) * 2, // Equivalent to radius 45 * 2
//             showRank: false,
//           ),
//         ),
//       ),
//     );
//   }

//   Widget _buildInfoRow({
//     required IconData icon,
//     required String label,
//     required String value,
//     required double Function(double) scaleFor,
//     bool showDivider = false,
//   }) {
//     return Column(
//       crossAxisAlignment: CrossAxisAlignment.start,
//       children: [
//         Row(
//           crossAxisAlignment: CrossAxisAlignment.center, // Center vertically
//           children: [
//             // Icon with Consistent Styling (matching main profile)
//             Container(
//               padding: EdgeInsets.all(scaleFor(6)),
//               decoration: BoxDecoration(
//                 color: AppColor.primaryUltraLight,
//                 borderRadius: BorderRadius.circular(scaleFor(8)),
//               ),
//               child: Icon(icon, size: scaleFor(18), color: AppColor.primary),
//             ),
//             SizedBox(width: scaleFor(12)),
//             // Value only (no label) - Left aligned, vertically centered
//             Expanded(
//               child: Text(
//                 value,
//                 textAlign: TextAlign.left, // Left aligned horizontally
//                 style: AppTypography.body.withColor(Colors.black87),
//                 maxLines: 3,
//                 overflow: TextOverflow.ellipsis,
//               ),
//             ),
//           ],
//         ),
//         // Divider for better separation between items - Consistent spacing
//         if (showDivider) ...[
//           SizedBox(height: scaleFor(12)),
//           Divider(height: 1, thickness: 1, color: Colors.grey.shade300),
//           SizedBox(height: scaleFor(12)),
//         ] else ...[
//           SizedBox(height: scaleFor(12)),
//         ],
//       ],
//     );
//   }

//   String _formatDate(DateTime date) {
//     final now = DateTime.now();
//     final difference = date.difference(
//       now,
//     ); // Reversed to handle future dates naturally

//     if (date.year <= 1970) return 'N/A';

//     if (difference.inDays.abs() == 0) {
//       return 'Today';
//     } else if (difference.inDays == 1) {
//       return 'Tomorrow';
//     } else if (difference.inDays == -1) {
//       return 'Yesterday';
//     } else if (difference.inDays > 0 && difference.inDays < 30) {
//       return 'In ${difference.inDays} days';
//     } else if (difference.inDays < 0 && difference.inDays > -7) {
//       return '${difference.inDays.abs()} days ago';
//     } else {
//       return '${date.day}/${date.month}/${date.year}';
//     }
//   }

//   /// Check if member has any social links
//   bool _hasAnySocialLink(SocialLinks? socialLinks) {
//     if (socialLinks == null) return false;
//     return (socialLinks.facebook != null && socialLinks.facebook!.isNotEmpty) ||
//         (socialLinks.instagram != null && socialLinks.instagram!.isNotEmpty) ||
//         (socialLinks.linkedin != null && socialLinks.linkedin!.isNotEmpty) ||
//         (socialLinks.twitter != null && socialLinks.twitter!.isNotEmpty) ||
//         (socialLinks.youtube != null && socialLinks.youtube!.isNotEmpty) ||
//         (socialLinks.website != null && socialLinks.website!.isNotEmpty);
//   }

//   /// Build social media links section
//   Widget _buildSocialLinks(
//     SocialLinks socialLinks,
//     double Function(double) scaleFor,
//   ) {
//     final links = <Map<String, dynamic>>[];
//     final isConnected = _connectionStatus == 'connected';

//     if (socialLinks.facebook != null && socialLinks.facebook!.isNotEmpty) {
//       links.add({
//         'icon': Icons.facebook,
//         'url': socialLinks.facebook!,
//         'label': 'Facebook',
//       });
//     }
//     if (socialLinks.instagram != null && socialLinks.instagram!.isNotEmpty) {
//       links.add({
//         'icon': Icons.camera_alt,
//         'url': socialLinks.instagram!,
//         'label': 'Instagram',
//       });
//     }
//     if (socialLinks.linkedin != null && socialLinks.linkedin!.isNotEmpty) {
//       links.add({
//         'icon': Icons.work,
//         'url': socialLinks.linkedin!,
//         'label': 'LinkedIn',
//       });
//     }
//     if (socialLinks.twitter != null && socialLinks.twitter!.isNotEmpty) {
//       links.add({
//         'icon': Icons.alternate_email,
//         'url': socialLinks.twitter!,
//         'label': 'Twitter',
//       });
//     }
//     if (socialLinks.youtube != null && socialLinks.youtube!.isNotEmpty) {
//       links.add({
//         'icon': Icons.play_circle_outline,
//         'url': socialLinks.youtube!,
//         'label': 'YouTube',
//       });
//     }
//     if (socialLinks.website != null && socialLinks.website!.isNotEmpty) {
//       links.add({
//         'icon': Icons.language,
//         'url': socialLinks.website!,
//         'label': 'Website',
//       });
//     }

//     if (links.isEmpty) return const SizedBox.shrink();

//     return Wrap(
//       spacing: scaleFor(12),
//       runSpacing: scaleFor(12),
//       children: links.map((link) {
//         return InkWell(
//           onTap: isConnected
//               ? () async {
//                   // Open links when connected
//                   try {
//                     String? urlString = link['url'] as String?;

//                     // Validate URL string
//                     if (urlString == null || urlString.trim().isEmpty) {
//                       if (mounted) {
//                         ScaffoldMessenger.of(context).showSnackBar(
//                           SnackBar(
//                             content: Text(
//                               '${link['label']} link is not available',
//                             ),
//                             backgroundColor: AppColor.error,
//                             duration: const Duration(seconds: 2),
//                           ),
//                         );
//                       }
//                       return;
//                     }

//                     urlString = urlString.trim();

//                     // Ensure URL has a protocol
//                     if (!urlString.startsWith('http://') &&
//                         !urlString.startsWith('https://')) {
//                       // Add https:// if no protocol is present
//                       urlString = 'https://$urlString';
//                     }

//                     final url = Uri.parse(urlString);

//                     // Validate URI - must have a scheme and either authority or path
//                     if (!url.hasScheme ||
//                         (!url.hasAuthority && url.path.isEmpty)) {
//                       if (mounted) {
//                         ScaffoldMessenger.of(context).showSnackBar(
//                           SnackBar(
//                             content: Text(
//                               'Invalid ${link['label']} URL format',
//                             ),
//                             backgroundColor: AppColor.error,
//                             duration: const Duration(seconds: 2),
//                           ),
//                         );
//                       }
//                       return;
//                     }

//                     // Try to launch the URL
//                     try {
//                       // First try with external application mode (opens in browser)
//                       await launchUrl(
//                         url,
//                         mode: LaunchMode.externalApplication,
//                       );
//                     } catch (launchError) {
//                       // If external application fails, try with platform default mode
//                       try {
//                         await launchUrl(url, mode: LaunchMode.platformDefault);
//                       } catch (e) {
//                         // If both modes fail, show error
//                         if (mounted) {
//                           ScaffoldMessenger.of(context).showSnackBar(
//                             SnackBar(
//                               content: Text(
//                                 'Could not open ${link['label']}. Please check if the URL is valid.',
//                               ),
//                               backgroundColor: AppColor.error,
//                               duration: const Duration(seconds: 3),
//                             ),
//                           );
//                         }
//                       }
//                     }
//                   } catch (e) {
//                     if (mounted) {
//                       ScaffoldMessenger.of(context).showSnackBar(
//                         SnackBar(
//                           content: Text(
//                             'Error opening ${link['label']}: ${e.toString()}',
//                           ),
//                           backgroundColor: AppColor.error,
//                           duration: const Duration(seconds: 3),
//                         ),
//                       );
//                     }
//                   }
//                 }
//               : () {
//                   // Show message when not connected
//                   if (mounted) {
//                     ScaffoldMessenger.of(context).showSnackBar(
//                       const SnackBar(
//                         content: Text('Connect to view social media links'),
//                         backgroundColor: AppColor.buttonbackgroundcolor,
//                         duration: Duration(seconds: 2),
//                       ),
//                     );
//                   }
//                 },
//           borderRadius: BorderRadius.circular(scaleFor(10)),
//           child: Container(
//             padding: EdgeInsets.symmetric(
//               horizontal: scaleFor(12),
//               vertical: scaleFor(8),
//             ),
//             decoration: BoxDecoration(
//               color: isConnected
//                   ? AppColor.primaryUltraLight
//                   : AppColor.primaryUltraLight.withValues(alpha: 0.5),
//               borderRadius: BorderRadius.circular(scaleFor(10)),
//               border: Border.all(
//                 color: isConnected
//                     ? AppColor.primary.withValues(alpha: 0.3)
//                     : AppColor.primary.withValues(alpha: 0.1),
//                 width: isConnected ? 1.5 : 1,
//               ),
//               boxShadow: isConnected
//                   ? [
//                       BoxShadow(
//                         color: AppColor.primary.withValues(alpha: 0.1),
//                         blurRadius: 4,
//                         offset: const Offset(0, 2),
//                       ),
//                     ]
//                   : null,
//             ),
//             child: Row(
//               mainAxisSize: MainAxisSize.min,
//               children: [
//                 Icon(
//                   link['icon'] as IconData,
//                   size: scaleFor(16),
//                   color: isConnected
//                       ? AppColor.primary
//                       : AppColor.primary.withValues(alpha: 0.5),
//                 ),
//                 SizedBox(width: scaleFor(6)),
//                 Text(
//                   link['label'] as String,
//                   style: AppTypography.caption.semiBold.withColor(
//                     isConnected
//                         ? AppColor.primary
//                         : AppColor.primary.withValues(alpha: 0.5),
//                   ),
//                 ),
//               ],
//             ),
//           ),
//         );
//       }).toList(),
//     );
//   }

//   Widget _buildSectionHeader(String title, double Function(double) scaleFor) {
//     return Padding(
//       padding: EdgeInsets.only(bottom: scaleFor(12)),
//       child: Text(
//         title.toUpperCase(),
//         style: AppTypography.caption.semiBold.copyWith(
//           color: AppColor.textTertiary,
//           letterSpacing: 1.1,
//           fontSize: scaleFor(11),
//         ),
//       ),
//     );
//   }

//   Widget _buildBulletRow(
//     String text,
//     IconData icon,
//     double Function(double) scaleFor,
//   ) {
//     return Padding(
//       padding: EdgeInsets.only(bottom: scaleFor(8)),
//       child: Row(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           Icon(
//             icon,
//             size: scaleFor(16),
//             color: AppColor.primary.withValues(alpha: 0.7),
//           ),
//           SizedBox(width: scaleFor(12)),
//           Expanded(
//             child: Text(
//               text,
//               style: AppTypography.body.withColor(Colors.black87),
//             ),
//           ),
//         ],
//       ),
//     );
//   }

//   Widget _buildChipList(
//     List<String> items,
//     Color color,
//     double Function(double) scaleFor,
//   ) {
//     return Wrap(
//       spacing: scaleFor(8),
//       runSpacing: scaleFor(8),
//       children: items
//           .map(
//             (item) => Container(
//               padding: EdgeInsets.symmetric(
//                 horizontal: scaleFor(12),
//                 vertical: scaleFor(6),
//               ),
//               decoration: BoxDecoration(
//                 color: color.withValues(alpha: 0.08),
//                 borderRadius: BorderRadius.circular(scaleFor(20)),
//                 border: Border.all(color: color.withValues(alpha: 0.2)),
//               ),
//               child: Text(
//                 item,
//                 style: AppTypography.caption.semiBold.copyWith(
//                   color: color.withValues(alpha: 0.8),
//                   fontSize: scaleFor(12),
//                 ),
//               ),
//             ),
//           )
//           .toList(),
//     );
//   }

//   Widget _buildCircleRow(dynamic circle, double Function(double) scaleFor) {
//     return Padding(
//       padding: EdgeInsets.only(bottom: scaleFor(12)),
//       child: Row(
//         children: [
//           Container(
//             width: scaleFor(40),
//             height: scaleFor(40),
//             decoration: BoxDecoration(
//               color: AppColor.primaryUltraLight,
//               shape: BoxShape.circle,
//               image: _isValidLogoUrl(circle.logoUrl)
//                   ? DecorationImage(
//                       image: NetworkImage(_formatLogoUrl(circle.logoUrl!)),
//                       fit: BoxFit.cover,
//                     )
//                   : null,
//             ),
//             child: !_isValidLogoUrl(circle.logoUrl)
//                 ? Padding(
//                     padding: EdgeInsets.all(scaleFor(6)),
//                     child: Image.asset(
//                       'assets/circlelogo.png',
//                       fit: BoxFit.contain,
//                     ),
//                   )
//                 : null,
//           ),
//           SizedBox(width: scaleFor(16)),
//           Expanded(
//             child: Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [
//                 Text(
//                   circle.name,
//                   style: AppTypography.body.semiBold.withColor(Colors.black87),
//                 ),
//                 Text(
//                   'Joined: ${_formatDate(circle.joinedAt)}',
//                   style: AppTypography.caption.withColor(Colors.grey),
//                 ),
//               ],
//             ),
//           ),
//         ],
//       ),
//     );
//   }

//   bool _isValidLogoUrl(String? url) {
//     if (url == null || url.isEmpty) return false;
//     if (url.startsWith('http')) return true;
//     if (url.contains('.') && (url.contains('/') || url.contains('\\'))) {
//       return true;
//     }
//     return false;
//   }

//   String _formatLogoUrl(String url) {
//     if (url.startsWith('http')) return url;
//     final baseUrl = 'https://peersunity.com';
//     if (url.startsWith('/')) return '$baseUrl$url';
//     return '$baseUrl/$url';
//   }
// }
