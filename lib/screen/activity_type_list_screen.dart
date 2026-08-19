// import 'package:flutter/material.dart';
// import 'package:unity/shared_widgets/shared_app_bar.dart';
// import 'package:unity/screen/main_layout_screen.dart';
// import 'package:unity/theme/color/app_color.dart';
// import 'package:unity/theme/typography/app_typography.dart';
// import 'package:unity/widgets/bottom_nav_bar.dart';
// import 'package:unity/features/p2p_meetings/presentation/screens/peer_meeting_form_screen.dart';
// import 'package:unity/screen/deal_form_screen.dart';
// import 'package:unity/screen/referral_passed_form_screen.dart';
// import 'package:unity/screen/referral_received_form_screen.dart';
// import 'package:unity/features/testimonials/presentation/screens/testimonial_form_screen.dart';

// class ActivityTypeListScreen extends StatelessWidget {
//   const ActivityTypeListScreen({super.key});

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       backgroundColor: Colors.grey.shade100,
//       appBar: SharedAppBar(
//         backgroundColor: Colors.white,
//         elevation: 0,
//         leading: IconButton(
//           icon: const Icon(Icons.arrow_back, color: Colors.black),
//           onPressed: () => Navigator.pop(context),
//         ),
//         title: Text(
//           'Activity Type List',
//           style: AppTypography.title.withColor(Colors.black),
//         ),
//         actions: [
//           TextButton(
//             onPressed: () {},
//             child: Text(
//               'Create Post',
//               style: AppTypography.button.withColor(
//                 AppColor.buttonbackgroundcolor,
//               ),
//             ),
//           ),
//         ],
//       ),
//       body: ListView(
//         padding: const EdgeInsets.all(16),
//         children: [
//           _buildActivityCard(
//             context,
//             icon: Icons.people,
//             title: 'Peer Meeting',
//             description: 'Log a one-on-one meeting with a community peer.',
//             onTap: () {
//               Navigator.push(
//                 context,
//                 MaterialPageRoute(
//                   builder: (context) => const PeerMeetingFormScreen(),
//                 ),
//               );
//             },
//           ),
//           const SizedBox(height: 12),
//           _buildActivityCard(
//             context,
//             icon: Icons.diamond,
//             title: 'Deal',
//             description: 'Announce or log a business deal made.',
//             onTap: () {
//               Navigator.push(
//                 context,
//                 MaterialPageRoute(builder: (context) => const DealFormScreen()),
//               );
//             },
//           ),
//           const SizedBox(height: 12),
//           _buildActivityCard(
//             context,
//             icon: Icons.arrow_upward,
//             title: 'Referral Passed',
//             description: 'Submit a referral given to another peer.',
//             onTap: () {
//               Navigator.push(
//                 context,
//                 MaterialPageRoute(
//                   builder: (context) => const ReferralPassedFormScreen(),
//                 ),
//               );
//             },
//           ),
//           const SizedBox(height: 12),
//           _buildActivityCard(
//             context,
//             icon: Icons.arrow_downward,
//             title: 'Referral Received',
//             description: 'Acknowledge a referral received from a peer.',
//             onTap: () {
//               Navigator.push(
//                 context,
//                 MaterialPageRoute(
//                   builder: (context) => const ReferralReceivedFormScreen(),
//                 ),
//               );
//             },
//           ),
//           const SizedBox(height: 12),
//           _buildActivityCard(
//             context,
//             icon: Icons.star,
//             title: 'Testimonial',
//             description: 'Write a positive review for another peer.',
//             onTap: () {
//               Navigator.push(
//                 context,
//                 MaterialPageRoute(
//                   builder: (context) => const TestimonialFormScreen(),
//                 ),
//               );
//             },
//           ),
//           const SizedBox(height: 12),
//           _buildActivityCard(
//             context,
//             icon: Icons.campaign,
//             title: 'Community Shout-out',
//             description: 'A general post to praise or thank someone.',
//             onTap: () {
//               ScaffoldMessenger.of(context).showSnackBar(
//                 const SnackBar(
//                   content: Text('Community Shout-out coming soon!'),
//                 ),
//               );
//             },
//           ),
//         ],
//       ),
//       bottomNavigationBar: BottomNavBar(
//         currentIndex: 2,
//         onTap: (index) {
//           if (index == 2) return;
//           Navigator.pushAndRemoveUntil(
//             context,
//             MaterialPageRoute(
//               builder: (context) => MainLayoutScreen(initialIndex: index),
//             ),
//             (route) => false,
//           );
//         },
//       ),
//     );
//   }

//   Widget _buildActivityCard(
//     BuildContext context, {
//     required IconData icon,
//     required String title,
//     required String description,
//     required VoidCallback onTap,
//   }) {
//     return Card(
//       elevation: 0,
//       shape: RoundedRectangleBorder(
//         borderRadius: BorderRadius.circular(12),
//         side: BorderSide(color: Colors.grey.shade200),
//       ),
//       child: ListTile(
//         contentPadding: const EdgeInsets.symmetric(
//           horizontal: 16,
//           vertical: 12,
//         ),
//         leading: Container(
//           width: 48,
//           height: 48,
//           decoration: BoxDecoration(
//             color: AppColor.buttonbackgroundcolor.withValues(alpha: 0.1),
//             borderRadius: BorderRadius.circular(8),
//           ),
//           child: Icon(icon, color: AppColor.buttonbackgroundcolor, size: 24),
//         ),
//         title: Text(title, style: AppTypography.titleSmall),
//         subtitle: Padding(
//           padding: const EdgeInsets.only(top: 4),
//           child: Text(
//             description,
//             style: AppTypography.bodyMedium.withColor(Colors.grey.shade600),
//           ),
//         ),
//         trailing: Container(
//           padding: const EdgeInsets.all(6),
//           decoration: BoxDecoration(
//             color: AppColor.backgroundLight,
//             borderRadius: BorderRadius.circular(6),
//           ),
//           child: Icon(
//             Icons.arrow_forward_ios,
//             size: 12,
//             color: AppColor.iconSecondary,
//           ),
//         ),
//         onTap: onTap,
//       ),
//     );
//   }
// }
