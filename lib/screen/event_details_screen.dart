// import 'package:flutter/material.dart';
// import 'package:unity/theme/color/app_color.dart';
// import 'package:unity/theme/typography/app_typography.dart';
// import 'package:unity/theme/avatar/app_avatar_sizes.dart';
// import 'package:unity/widgets/bottom_nav_bar.dart';
// import 'package:unity/models/event_model.dart';
// import 'package:unity/screen/rsvp_screen.dart';
// import 'package:unity/screen/add_to_calendar_screen.dart';
// import 'package:unity/screen/join_online_screen.dart';

// import 'package:unity/shared_widgets/shared_app_bar.dart';

// class EventDetailsScreen extends StatelessWidget {
//   final EventModel event;

//   const EventDetailsScreen({super.key, required this.event});

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       backgroundColor: Colors.white,
//       appBar: SharedAppBar(
//         backgroundColor: Colors.white,
//         elevation: 0,
//         leading: IconButton(
//           icon: const Icon(Icons.arrow_back, color: Colors.black),
//           onPressed: () => Navigator.pop(context),
//         ),
//         title: Text(
//           'Event Details',
//           style: AppTypography.title.withColor(Colors.black),
//         ),
//       ),
//       body: SingleChildScrollView(
//         child: Column(
//           crossAxisAlignment: CrossAxisAlignment.start,
//           children: [
//             // Banner Image
//             Container(
//               height: 200,
//               width: double.infinity,
//               decoration: BoxDecoration(
//                 color: Colors.grey.shade200,
//                 image: event.imageUrl != null
//                     ? DecorationImage(
//                         image: AssetImage(event.imageUrl!),
//                         fit: BoxFit.cover,
//                       )
//                     : null,
//               ),
//               child: event.imageUrl == null
//                   ? const Center(
//                       child: Icon(Icons.event, size: 64, color: Colors.grey),
//                     )
//                   : null,
//             ),

//             Padding(
//               padding: const EdgeInsets.all(20),
//               child: Column(
//                 crossAxisAlignment: CrossAxisAlignment.start,
//                 children: [
//                   // Event Title
//                   Text(
//                     event.title,
//                     style: AppTypography.headingLarge.withColor(Colors.black87),
//                   ),
//                   const SizedBox(height: 20),

//                   // Event Information
//                   Row(
//                     children: [
//                       Icon(
//                         Icons.calendar_today,
//                         size: 20,
//                         color: Colors.grey.shade600,
//                       ),
//                       const SizedBox(width: 8),
//                       Expanded(
//                         child: Text(
//                           '${_formatDate(event.date)} | ${event.time}',
//                           style: AppTypography.body.withColor(
//                             Colors.grey.shade700,
//                           ),
//                         ),
//                       ),
//                       IconButton(
//                         icon: const Icon(
//                           Icons.add,
//                           color: AppColor.buttonbackgroundcolor,
//                         ),
//                         onPressed: () {
//                           Navigator.push(
//                             context,
//                             MaterialPageRoute(
//                               builder: (context) =>
//                                   AddToCalendarScreen(event: event),
//                             ),
//                           );
//                         },
//                       ),
//                       IconButton(
//                         icon: const Icon(
//                           Icons.share,
//                           color: AppColor.buttonbackgroundcolor,
//                         ),
//                         onPressed: () {
//                           ScaffoldMessenger.of(context).showSnackBar(
//                             const SnackBar(content: Text('Event shared!')),
//                           );
//                         },
//                       ),
//                     ],
//                   ),
//                   const SizedBox(height: 12),
//                   Row(
//                     children: [
//                       Icon(
//                         Icons.location_on,
//                         size: 20,
//                         color: Colors.grey.shade600,
//                       ),
//                       const SizedBox(width: 8),
//                       Expanded(
//                         child: Column(
//                           crossAxisAlignment: CrossAxisAlignment.start,
//                           children: [
//                             Text(
//                               event.location,
//                               style: AppTypography.body.withColor(
//                                 Colors.grey.shade700,
//                               ),
//                             ),
//                             if (event.address != null)
//                               Text(
//                                 event.address!,
//                                 style: AppTypography.caption.withColor(
//                                   Colors.grey.shade500,
//                                 ),
//                               ),
//                           ],
//                         ),
//                       ),
//                     ],
//                   ),
//                   const SizedBox(height: 24),

//                   // About Section
//                   if (event.description != null) ...[
//                     Text(
//                       'About this event',
//                       style: AppTypography.title.withColor(Colors.black87),
//                     ),
//                     const SizedBox(height: 12),
//                     Text(
//                       event.description!,
//                       style: AppTypography.body
//                           .withColor(Colors.grey.shade700)
//                           .copyWith(height: 1.5),
//                     ),
//                     const SizedBox(height: 8),
//                     TextButton(
//                       onPressed: () {},
//                       child: const Text(
//                         'Read More',
//                         style: TextStyle(color: AppColor.buttonbackgroundcolor),
//                       ),
//                     ),
//                     const SizedBox(height: 24),
//                   ],

//                   // Speakers Section
//                   if (event.speakers != null && event.speakers!.isNotEmpty) ...[
//                     Text(
//                       'Speakers',
//                       style: AppTypography.title.withColor(Colors.black87),
//                     ),
//                     const SizedBox(height: 16),
//                     Row(
//                       children: event.speakers!.map((speaker) {
//                         return Expanded(
//                           child: Column(
//                             children: [
//                               CircleAvatar(
//                                 radius: AppAvatarSizes.large,
//                                 backgroundColor: Colors.grey.shade300,
//                                 backgroundImage: speaker.avatarUrl != null
//                                     ? AssetImage(speaker.avatarUrl!)
//                                     : null,
//                                 child: speaker.avatarUrl == null
//                                     ? Text(
//                                         speaker.name[0],
//                                         style: const TextStyle(
//                                           color: Colors.grey,
//                                           fontWeight: FontWeight.bold,
//                                         ),
//                                       )
//                                     : null,
//                               ),
//                               const SizedBox(height: 8),
//                               Text(
//                                 speaker.name,
//                                 style: AppTypography.labelMedium.semiBold
//                                     .withColor(Colors.black87),
//                                 textAlign: TextAlign.center,
//                               ),
//                               Text(
//                                 '${speaker.title}${speaker.company != null ? ', ${speaker.company}' : ''}',
//                                 style: AppTypography.labelSmall.withColor(
//                                   Colors.grey.shade600,
//                                 ),
//                                 textAlign: TextAlign.center,
//                               ),
//                             ],
//                           ),
//                         );
//                       }).toList(),
//                     ),
//                     const SizedBox(height: 24),
//                   ],

//                   // Register Button
//                   if (event.isOnline && event.meetingLink != null)
//                     SizedBox(
//                       width: double.infinity,
//                       child: ElevatedButton(
//                         onPressed: () {
//                           Navigator.push(
//                             context,
//                             MaterialPageRoute(
//                               builder: (context) =>
//                                   JoinOnlineScreen(event: event),
//                             ),
//                           );
//                         },
//                         style: ElevatedButton.styleFrom(
//                           backgroundColor: AppColor.buttonbackgroundcolor,
//                           padding: const EdgeInsets.symmetric(vertical: 16),
//                           shape: RoundedRectangleBorder(
//                             borderRadius: BorderRadius.circular(12),
//                           ),
//                         ),
//                         child: Text(
//                           'Join Online',
//                           style: AppTypography.button.withColor(Colors.white),
//                         ),
//                       ),
//                     )
//                   else
//                     SizedBox(
//                       width: double.infinity,
//                       child: ElevatedButton(
//                         onPressed: () {
//                           Navigator.push(
//                             context,
//                             MaterialPageRoute(
//                               builder: (context) => RSVPScreen(event: event),
//                             ),
//                           );
//                         },
//                         style: ElevatedButton.styleFrom(
//                           backgroundColor: AppColor.buttonbackgroundcolor,
//                           padding: const EdgeInsets.symmetric(vertical: 16),
//                           shape: RoundedRectangleBorder(
//                             borderRadius: BorderRadius.circular(12),
//                           ),
//                         ),
//                         child: Text(
//                           'Register Now',
//                           style: AppTypography.button.withColor(Colors.white),
//                         ),
//                       ),
//                     ),
//                   const SizedBox(height: 20),
//                 ],
//               ),
//             ),
//           ],
//         ),
//       ),
//       bottomNavigationBar: BottomNavBar(currentIndex: 2, onTap: (index) {}),
//     );
//   }

//   String _formatDate(DateTime date) {
//     const months = [
//       'January',
//       'February',
//       'March',
//       'April',
//       'May',
//       'June',
//       'July',
//       'August',
//       'September',
//       'October',
//       'November',
//       'December',
//     ];
//     return '${months[date.month - 1]} ${date.day}, ${date.year}';
//   }
// }
