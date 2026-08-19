// import 'package:flutter/material.dart';
// import 'package:unity/theme/color/app_color.dart';
// import 'package:unity/theme/typography/app_typography.dart';
// import 'package:unity/widgets/bottom_nav_bar.dart';
// import 'package:unity/models/event_model.dart';
// import 'package:unity/shared_widgets/shared_app_bar.dart';

// class AddToCalendarScreen extends StatefulWidget {
//   final EventModel event;

//   const AddToCalendarScreen({super.key, required this.event});

//   @override
//   State<AddToCalendarScreen> createState() => _AddToCalendarScreenState();
// }

// class _AddToCalendarScreenState extends State<AddToCalendarScreen> {
//   String _selectedCalendar = 'Personal';
//   String _selectedReminder = '15 minutes before';
//   bool _isAllDay = false;

//   final List<String> _calendars = ['Personal', 'Work', 'Family'];
//   final List<String> _reminders = [
//     '5 minutes before',
//     '15 minutes before',
//     '30 minutes before',
//     '1 hour before',
//     '1 day before',
//   ];

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       backgroundColor: Colors.white,
//       appBar: SharedAppBar(
//         backgroundColor: Colors.white,
//         elevation: 0,
//         leading: IconButton(
//           icon: const Icon(Icons.close, color: Colors.black),
//           onPressed: () => Navigator.pop(context),
//         ),
//         title: Text(
//           'Add to Calendar',
//           style: AppTypography.title.withColor(Colors.black),
//         ),
//       ),
//       body: SingleChildScrollView(
//         padding: const EdgeInsets.all(20),
//         child: Column(
//           crossAxisAlignment: CrossAxisAlignment.start,
//           children: [
//             // Event Card
//             Container(
//               padding: const EdgeInsets.all(16),
//               decoration: BoxDecoration(
//                 color: Colors.grey.shade50,
//                 borderRadius: BorderRadius.circular(12),
//                 border: Border.all(color: Colors.grey.shade200),
//               ),
//               child: Row(
//                 children: [
//                   Icon(
//                     Icons.calendar_today,
//                     color: AppColor.buttonbackgroundcolor,
//                   ),
//                   const SizedBox(width: 12),
//                   Expanded(
//                     child: Column(
//                       crossAxisAlignment: CrossAxisAlignment.start,
//                       children: [
//                         Text(
//                           widget.event.title,
//                           style: AppTypography.titleSmall.withColor(
//                             Colors.black87,
//                           ),
//                         ),
//                         const SizedBox(height: 4),
//                         Text(
//                           '${_formatDate(widget.event.startAt)}, ${widget.event.displayTime}',
//                           style: AppTypography.bodyMedium.withColor(
//                             Colors.grey.shade600,
//                           ),
//                         ),
//                       ],
//                     ),
//                   ),
//                 ],
//               ),
//             ),
//             const SizedBox(height: 24),

//             // Calendar Selection
//             _buildSettingRow(
//               icon: Icons.calendar_today,
//               label: 'Calendar',
//               child: DropdownButton<String>(
//                 value: _selectedCalendar,
//                 underline: const SizedBox(),
//                 isExpanded: true,
//                 items: _calendars.map((String calendar) {
//                   return DropdownMenuItem<String>(
//                     value: calendar,
//                     child: Text(calendar),
//                   );
//                 }).toList(),
//                 onChanged: (String? newValue) {
//                   if (newValue != null) {
//                     setState(() => _selectedCalendar = newValue);
//                   }
//                 },
//               ),
//             ),
//             const SizedBox(height: 20),

//             // Set Reminder
//             _buildSettingRow(
//               icon: Icons.notifications,
//               label: 'Set Reminder',
//               child: DropdownButton<String>(
//                 value: _selectedReminder,
//                 underline: const SizedBox(),
//                 isExpanded: true,
//                 items: _reminders.map((String reminder) {
//                   return DropdownMenuItem<String>(
//                     value: reminder,
//                     child: Text(reminder),
//                   );
//                 }).toList(),
//                 onChanged: (String? newValue) {
//                   if (newValue != null) {
//                     setState(() => _selectedReminder = newValue);
//                   }
//                 },
//               ),
//             ),
//             const SizedBox(height: 20),

//             // All-Day Toggle
//             _buildSettingRow(
//               icon: Icons.wb_sunny,
//               label: 'All-Day',
//               child: Switch(
//                 value: _isAllDay,
//                 onChanged: (value) {
//                   setState(() => _isAllDay = value);
//                 },
//                 activeThumbColor: AppColor.buttonbackgroundcolor,
//               ),
//             ),
//             const SizedBox(height: 32),

//             // Add to Calendar Button
//             SizedBox(
//               width: double.infinity,
//               child: ElevatedButton(
//                 onPressed: () {
//                   ScaffoldMessenger.of(context).showSnackBar(
//                     const SnackBar(
//                       content: Text('Event added to calendar!'),
//                       backgroundColor: Colors.green,
//                     ),
//                   );
//                   Navigator.pop(context);
//                 },
//                 style: ElevatedButton.styleFrom(
//                   backgroundColor: AppColor.buttonbackgroundcolor,
//                   padding: const EdgeInsets.symmetric(vertical: 16),
//                   shape: RoundedRectangleBorder(
//                     borderRadius: BorderRadius.circular(12),
//                   ),
//                 ),
//                 child: Text('Add to Calendar', style: AppTypography.button),
//               ),
//             ),
//             const SizedBox(height: 12),

//             // Cancel Button
//             SizedBox(
//               width: double.infinity,
//               child: TextButton(
//                 onPressed: () => Navigator.pop(context),
//                 child: Text(
//                   'Cancel',
//                   style: AppTypography.button.withColor(
//                     AppColor.buttonbackgroundcolor,
//                   ),
//                 ),
//               ),
//             ),
//           ],
//         ),
//       ),
//       bottomNavigationBar: BottomNavBar(currentIndex: 2, onTap: (index) {}),
//     );
//   }

//   Widget _buildSettingRow({
//     required IconData icon,
//     required String label,
//     required Widget child,
//   }) {
//     return Row(
//       children: [
//         Icon(icon, size: 24, color: Colors.grey.shade600),
//         const SizedBox(width: 16),
//         Expanded(
//           child: Text(
//             label,
//             style: AppTypography.titleSmall.medium.withColor(Colors.black87),
//           ),
//         ),
//         const SizedBox(width: 16),
//         Expanded(flex: 2, child: child),
//       ],
//     );
//   }

//   String _formatDate(DateTime date) {
//     const weekdays = [
//       'Monday',
//       'Tuesday',
//       'Wednesday',
//       'Thursday',
//       'Friday',
//       'Saturday',
//       'Sunday',
//     ];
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
//     return '${weekdays[date.weekday - 1]}, ${months[date.month - 1]} ${date.day}';
//   }
// }
