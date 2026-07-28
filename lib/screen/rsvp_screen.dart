import 'package:flutter/material.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/widgets/bottom_nav_bar.dart';
import 'package:unity/models/event_model.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';

class RSVPScreen extends StatefulWidget {
  final EventModel event;

  const RSVPScreen({super.key, required this.event});

  @override
  State<RSVPScreen> createState() => _RSVPScreenState();
}

class _RSVPScreenState extends State<RSVPScreen> {
  bool _isAttending = true;
  int _additionalGuests = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: SharedAppBar(title: Text('RSVP')),
      body: SingleChildScrollView(
        child: Column(
          children: [
            // Banner Image
            AspectRatio(
              aspectRatio: 1.8,
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.grey.shade200,
                  image: DecorationImage(
                    image: widget.event.resolvedImageUrl.startsWith('http')
                        ? NetworkImage(widget.event.resolvedImageUrl)
                              as ImageProvider
                        : AssetImage(widget.event.resolvedImageUrl),
                    fit: BoxFit.cover,
                  ),
                ),
              ),
            ),

            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Event Title
                  Text(
                    widget.event.title,
                    style: AppTypography.headingMedium.withColor(
                      Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Event Information
                  Row(
                    children: [
                      Icon(
                        Icons.calendar_today,
                        size: 18,
                        color: Colors.grey.shade600,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '${_formatDate(widget.event.startAt)} | ${widget.event.displayTime}',
                          style: AppTypography.body.withColor(
                            Colors.grey.shade700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Icon(
                        Icons.location_on,
                        size: 18,
                        color: Colors.grey.shade600,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          widget.event.locationText ??
                              widget.event.location?.text ??
                              (widget.event.mode?.toLowerCase() == 'online'
                                  ? 'Online'
                                  : 'In-Person'),
                          style: AppTypography.body.withColor(
                            Colors.grey.shade700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 32),

                  // Attendance Question
                  Text(
                    'Will you be attending?',
                    style: AppTypography.titleSmall.withColor(Colors.black87),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: _buildAttendanceButton(
                          label: "I'm Going",
                          isSelected: _isAttending,
                          onTap: () => setState(() => _isAttending = true),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _buildAttendanceButton(
                          label: "Can't Make It",
                          isSelected: !_isAttending,
                          onTap: () => setState(() => _isAttending = false),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 32),

                  // Additional Guests
                  if (_isAttending) ...[
                    Row(
                      children: [
                        Icon(
                          Icons.person,
                          size: 20,
                          color: Colors.grey.shade600,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Additional Guests',
                          style: AppTypography.titleSmall.withColor(
                            Colors.black87,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        IconButton(
                          icon: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              border: Border.all(color: Colors.grey.shade300),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(Icons.remove, size: 20),
                          ),
                          onPressed: () {
                            if (_additionalGuests > 0) {
                              setState(() => _additionalGuests--);
                            }
                          },
                        ),
                        const SizedBox(width: 16),
                        Text(
                          '$_additionalGuests',
                          style: AppTypography.title.withColor(Colors.black87),
                        ),
                        const SizedBox(width: 16),
                        IconButton(
                          icon: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: AppColor.buttonbackgroundcolor,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(
                              Icons.add,
                              size: 20,
                              color: Colors.white,
                            ),
                          ),
                          onPressed: () {
                            setState(() => _additionalGuests++);
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 32),
                  ],

                  // Confirm Button
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              _isAttending
                                  ? 'RSVP confirmed! See you at the event.'
                                  : 'RSVP declined.',
                            ),
                            backgroundColor: Colors.green,
                          ),
                        );
                        Navigator.pop(context);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColor.buttonbackgroundcolor,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text('Confirm RSVP', style: AppTypography.button),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: BottomNavBar(currentIndex: 2, onTap: (index) {}),
    );
  }

  Widget _buildAttendanceButton({
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: isSelected ? AppColor.buttonbackgroundcolor : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected
                ? AppColor.buttonbackgroundcolor
                : AppColor.buttonbackgroundcolor,
            width: 2,
          ),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: AppTypography.body.semiBold.withColor(
            isSelected ? Colors.white : AppColor.buttonbackgroundcolor,
          ),
        ),
      ),
    );
  }

  String _formatDate(DateTime date) {
    const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${weekdays[date.weekday - 1]}, ${months[date.month - 1]} ${date.day}, ${date.year}';
  }
}
