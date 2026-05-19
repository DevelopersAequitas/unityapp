// import 'package:flutter/material.dart';
// import 'package:unity/theme/color/app_color.dart';
// import 'package:unity/theme/typography/app_typography.dart';
// import 'package:unity/widgets/bottom_nav_bar.dart';
// import 'package:unity/models/event_model.dart';
// import 'package:unity/screen/event_details_screen.dart';

// import 'package:unity/shared_widgets/shared_app_bar.dart';

// class EventsListScreen extends StatefulWidget {
//   const EventsListScreen({super.key});

//   @override
//   State<EventsListScreen> createState() => _EventsListScreenState();
// }

// class _EventsListScreenState extends State<EventsListScreen>
//     with SingleTickerProviderStateMixin {
//   final TextEditingController _searchController = TextEditingController();
//   String _selectedFilter = 'All';
//   late TabController _tabController;

//   final List<EventModel> _allEvents = [
//     EventModel(
//       id: '1',
//       title: 'Tech Conference 2024',
//       date: DateTime(2024, 10, 28),
//       time: '9:00 AM',
//       location: 'Convention Center',
//       address: '123 Main Street, Anytown',
//       description:
//           'Join us for an exciting tech conference featuring the latest innovations.',
//     ),
//     EventModel(
//       id: '2',
//       title: 'Community Music Festival',
//       date: DateTime(2024, 11, 5),
//       time: '12:00 PM',
//       location: 'Central Park',
//       address: 'Central Park, Downtown',
//       description: 'A day of music, food, and community celebration.',
//     ),
//     EventModel(
//       id: '3',
//       title: 'Art & Design Workshop',
//       date: DateTime(2024, 11, 12),
//       time: '2:00 PM-5:00 PM',
//       location: 'Creative Studio, Downtown',
//       address: '456 Art Street, Creative District',
//       description: 'Learn from industry experts in this hands-on workshop.',
//     ),
//     EventModel(
//       id: '4',
//       title: 'Summer Networking Event',
//       date: DateTime(2024, 9, 15),
//       time: '10:00 AM',
//       location: 'Business Center',
//       address: '789 Business Ave',
//       description: 'Network with industry professionals.',
//       isPast: true,
//     ),
//     EventModel(
//       id: '5',
//       title: 'Spring Workshop Series',
//       date: DateTime(2024, 8, 20),
//       time: '2:00 PM',
//       location: 'Learning Hub',
//       address: '321 Education St',
//       description: 'Educational workshops for professionals.',
//       isPast: true,
//     ),
//   ];

//   @override
//   void initState() {
//     super.initState();
//     _tabController = TabController(length: 2, vsync: this);
//   }

//   @override
//   void dispose() {
//     _tabController.dispose();
//     _searchController.dispose();
//     super.dispose();
//   }

//   List<EventModel> get _upcomingEvents {
//     var events = _allEvents.where((event) => !event.isPast).toList();
//     return _applyFilters(events);
//   }

//   List<EventModel> get _pastEvents {
//     var events = _allEvents.where((event) => event.isPast).toList();
//     return _applyFilters(events);
//   }

//   List<EventModel> _applyFilters(List<EventModel> events) {
//     if (_selectedFilter != 'All') {
//       final now = DateTime.now();
//       events = events.where((event) {
//         switch (_selectedFilter) {
//           case 'Today':
//             return event.date.year == now.year &&
//                 event.date.month == now.month &&
//                 event.date.day == now.day;
//           case 'This Weekend':
//             final daysUntilWeekend = 6 - now.weekday;
//             final weekendStart = now.add(Duration(days: daysUntilWeekend));
//             final weekendEnd = weekendStart.add(const Duration(days: 1));
//             return event.date.isAfter(
//                   weekendStart.subtract(const Duration(days: 1)),
//                 ) &&
//                 event.date.isBefore(weekendEnd.add(const Duration(days: 1)));
//           case 'This Month':
//             return event.date.year == now.year && event.date.month == now.month;
//           default:
//             return true;
//         }
//       }).toList();
//     }

//     if (_searchController.text.isNotEmpty) {
//       final query = _searchController.text.toLowerCase();
//       events = events.where((event) {
//         return event.title.toLowerCase().contains(query) ||
//             event.location.toLowerCase().contains(query);
//       }).toList();
//     }

//     return events;
//   }

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       backgroundColor: Colors.grey.shade50,
//       appBar: SharedAppBar(
//         backgroundColor: Colors.white,
//         elevation: 0,
//         leading: IconButton(
//           icon: const Icon(Icons.arrow_back, color: Colors.black),
//           onPressed: () => Navigator.pop(context),
//         ),
//         title: Text(
//           'Events List',
//           style: AppTypography.title.withColor(Colors.black),
//         ),
//         bottom: TabBar(
//           controller: _tabController,
//           labelColor: AppColor.buttonbackgroundcolor,
//           unselectedLabelColor: Colors.grey.shade600,
//           indicatorColor: AppColor.buttonbackgroundcolor,
//           indicatorWeight: 3,
//           labelStyle: AppTypography.bodySmall.copyWith(
//             fontWeight: FontWeight.w600,
//           ),
//           unselectedLabelStyle: AppTypography.bodySmall.copyWith(
//             fontWeight: FontWeight.w500,
//           ),
//           tabs: const [
//             Tab(text: 'Upcoming'),
//             Tab(text: 'Past Events'),
//           ],
//         ),
//       ),
//       body: Column(
//         children: [
//           // Search Bar
//           Container(
//             color: Colors.white,
//             padding: const EdgeInsets.all(16),
//             child: Row(
//               children: [
//                 Expanded(
//                   child: TextField(
//                     controller: _searchController,
//                     onChanged: (_) => setState(() {}),
//                     decoration: InputDecoration(
//                       hintText: 'Search events...',
//                       prefixIcon: const Icon(Icons.search, color: Colors.grey),
//                       suffixIcon: IconButton(
//                         icon: const Icon(Icons.filter_list, color: Colors.grey),
//                         onPressed: () {
//                           // Filter functionality can be added here
//                         },
//                       ),
//                       border: OutlineInputBorder(
//                         borderRadius: BorderRadius.circular(12),
//                         borderSide: BorderSide(color: Colors.grey.shade300),
//                       ),
//                       enabledBorder: OutlineInputBorder(
//                         borderRadius: BorderRadius.circular(12),
//                         borderSide: BorderSide(color: Colors.grey.shade300),
//                       ),
//                       focusedBorder: OutlineInputBorder(
//                         borderRadius: BorderRadius.circular(12),
//                         borderSide: const BorderSide(
//                           color: AppColor.buttonbackgroundcolor,
//                         ),
//                       ),
//                       filled: true,
//                       fillColor: Colors.grey.shade50,
//                       contentPadding: const EdgeInsets.symmetric(
//                         horizontal: 16,
//                         vertical: 12,
//                       ),
//                     ),
//                   ),
//                 ),
//               ],
//             ),
//           ),

//           // Filter Tabs
//           Container(
//             color: Colors.white,
//             padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
//             child: Row(
//               children: [
//                 _buildFilterTab('All'),
//                 const SizedBox(width: 8),
//                 _buildFilterTab('Today'),
//                 const SizedBox(width: 8),
//                 _buildFilterTab('This Weekend'),
//                 const SizedBox(width: 8),
//                 _buildFilterTab('This Month'),
//               ],
//             ),
//           ),

//           const SizedBox(height: 8),

//           // Events List
//           Expanded(
//             child: TabBarView(
//               controller: _tabController,
//               children: [
//                 _buildEventsList(_upcomingEvents, isPast: false),
//                 _buildEventsList(_pastEvents, isPast: true),
//               ],
//             ),
//           ),
//         ],
//       ),
//       bottomNavigationBar: BottomNavBar(currentIndex: 2, onTap: (index) {}),
//     );
//   }

//   Widget _buildEventsList(List<EventModel> events, {required bool isPast}) {
//     if (events.isEmpty) {
//       return _buildEmptyState(isPast);
//     }

//     return ListView.builder(
//       padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
//       itemCount: events.length,
//       itemBuilder: (context, index) {
//         return _buildEventCard(events[index]);
//       },
//     );
//   }

//   Widget _buildFilterTab(String label) {
//     final isSelected = _selectedFilter == label;
//     return Expanded(
//       child: GestureDetector(
//         onTap: () {
//           setState(() {
//             _selectedFilter = label;
//           });
//         },
//         child: Container(
//           padding: const EdgeInsets.symmetric(vertical: 10),
//           decoration: BoxDecoration(
//             color: isSelected ? AppColor.buttonbackgroundcolor : Colors.white,
//             borderRadius: BorderRadius.circular(8),
//             border: Border.all(
//               color: isSelected
//                   ? AppColor.buttonbackgroundcolor
//                   : Colors.grey.shade300,
//               width: 1.5,
//             ),
//           ),
//           child: Text(
//             label,
//             textAlign: TextAlign.center,
//             style: AppTypography.labelSmall.copyWith(
//               fontWeight: FontWeight.w600,
//               color: isSelected ? Colors.white : Colors.grey.shade700,
//             ),
//           ),
//         ),
//       ),
//     );
//   }

//   Widget _buildEventCard(EventModel event) {
//     final month = _getMonthAbbreviation(event.date.month);
//     final day = event.date.day.toString();

//     return Container(
//       margin: const EdgeInsets.only(bottom: 12),
//       decoration: BoxDecoration(
//         color: Colors.white,
//         borderRadius: BorderRadius.circular(16),
//         boxShadow: [
//           BoxShadow(
//             color: Colors.grey.shade200,
//             blurRadius: 8,
//             offset: const Offset(0, 2),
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
//                 builder: (context) => EventDetailsScreen(event: event),
//               ),
//             );
//           },
//           borderRadius: BorderRadius.circular(16),
//           child: Padding(
//             padding: const EdgeInsets.all(16),
//             child: Row(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [
//                 // Date Display
//                 SizedBox(
//                   width: 70,
//                   child: Column(
//                     children: [
//                       Container(
//                         padding: const EdgeInsets.symmetric(
//                           vertical: 6,
//                           horizontal: 10,
//                         ),
//                         decoration: BoxDecoration(
//                           color: AppColor.buttonbackgroundcolor,
//                           borderRadius: BorderRadius.circular(8),
//                         ),
//                         child: Text(
//                           month,
//                           style: AppTypography.captionSmall.copyWith(
//                             color: Colors.white,
//                             fontWeight: FontWeight.w700,
//                             letterSpacing: 0.5,
//                           ),
//                         ),
//                       ),
//                       const SizedBox(height: 6),
//                       Container(
//                         padding: const EdgeInsets.symmetric(
//                           vertical: 6,
//                           horizontal: 10,
//                         ),
//                         decoration: BoxDecoration(
//                           color: Colors.white,
//                           borderRadius: BorderRadius.circular(8),
//                           border: Border.all(
//                             color: Colors.grey.shade300,
//                             width: 1.5,
//                           ),
//                         ),
//                         child: Text(
//                           day,
//                           style: AppTypography.title.bold.withColor(
//                             Colors.black87,
//                           ),
//                         ),
//                       ),
//                     ],
//                   ),
//                 ),
//                 const SizedBox(width: 16),
//                 // Event Details
//                 Expanded(
//                   child: Column(
//                     crossAxisAlignment: CrossAxisAlignment.start,
//                     children: [
//                       Text(
//                         event.title,
//                         style: AppTypography.h3.copyWith(color: Colors.black87),
//                         maxLines: 2,
//                         overflow: TextOverflow.ellipsis,
//                       ),
//                       const SizedBox(height: 10),
//                       Row(
//                         children: [
//                           Icon(
//                             Icons.access_time,
//                             size: 16,
//                             color: Colors.grey.shade600,
//                           ),
//                           const SizedBox(width: 6),
//                           Text(
//                             event.time,
//                             style: AppTypography.labelMedium.copyWith(
//                               color: Colors.grey.shade700,
//                             ),
//                           ),
//                         ],
//                       ),
//                       const SizedBox(height: 6),
//                       Row(
//                         children: [
//                           Icon(
//                             Icons.location_on,
//                             size: 16,
//                             color: Colors.grey.shade600,
//                           ),
//                           const SizedBox(width: 6),
//                           Expanded(
//                             child: Text(
//                               event.location,
//                               style: AppTypography.labelMedium.copyWith(
//                                 color: Colors.grey.shade700,
//                               ),
//                               maxLines: 1,
//                               overflow: TextOverflow.ellipsis,
//                             ),
//                           ),
//                         ],
//                       ),
//                     ],
//                   ),
//                 ),
//                 const SizedBox(width: 8),
//                 Container(
//                   padding: const EdgeInsets.all(6),
//                   decoration: BoxDecoration(
//                     color: AppColor.backgroundLight,
//                     borderRadius: BorderRadius.circular(6),
//                   ),
//                   child: Icon(
//                     Icons.chevron_right,
//                     color: AppColor.iconSecondary,
//                     size: 16,
//                   ),
//                 ),
//               ],
//             ),
//           ),
//         ),
//       ),
//     );
//   }

//   Widget _buildEmptyState(bool isPast) {
//     return Center(
//       child: Column(
//         mainAxisAlignment: MainAxisAlignment.center,
//         children: [
//           Container(
//             padding: const EdgeInsets.all(24),
//             decoration: BoxDecoration(
//               color: Colors.grey.shade100,
//               shape: BoxShape.circle,
//             ),
//             child: Icon(
//               isPast ? Icons.history : Icons.event_busy,
//               size: 64,
//               color: Colors.grey.shade400,
//             ),
//           ),
//           const SizedBox(height: 24),
//           Text(
//             isPast ? 'No Past Events' : 'No Upcoming Events',
//             style: AppTypography.title.withColor(Colors.grey.shade700),
//           ),
//           const SizedBox(height: 8),
//           Text(
//             isPast
//                 ? 'You haven\'t attended any events yet'
//                 : 'Try adjusting your filters to find events',
//             style: AppTypography.bodySmall.copyWith(
//               color: Colors.grey.shade500,
//             ),
//             textAlign: TextAlign.center,
//           ),
//         ],
//       ),
//     );
//   }

//   String _getMonthAbbreviation(int month) {
//     const months = [
//       'JAN',
//       'FEB',
//       'MAR',
//       'APR',
//       'MAY',
//       'JUN',
//       'JUL',
//       'AUG',
//       'SEP',
//       'OCT',
//       'NOV',
//       'DEC',
//     ];
//     return months[month - 1];
//   }
// }
