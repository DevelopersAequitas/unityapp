import 'package:flutter/material.dart';
import 'package:unity/services/p2p_meeting_service.dart';
import 'package:unity/models/p2p_meeting_model.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/widgets/shared_app_bar.dart';
import 'package:intl/intl.dart';

class MeetingRequestsScreen extends StatefulWidget {
  final bool showInboxOnly;

  const MeetingRequestsScreen({Key? key, this.showInboxOnly = true})
    : super(key: key);

  @override
  State<MeetingRequestsScreen> createState() => _MeetingRequestsScreenState();
}

class _MeetingRequestsScreenState extends State<MeetingRequestsScreen> {
  final P2PMeetingService _meetingService = P2PMeetingService();
  List<P2PMeetingRequest> _meetingRequests = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadMeetingRequests();
  }

  Future<void> _loadMeetingRequests() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final requests = await _meetingService.getPendingMeetingRequests();
      if (!mounted) return;

      setState(() {
        _meetingRequests = requests ?? [];
        _isLoading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _acceptMeeting(P2PMeetingRequest request) async {
    try {
      final result = await _meetingService.acceptMeetingRequest(request.id);
      if (!mounted) return;

      if (result != null) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Meeting accepted')));
        _loadMeetingRequests();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error: ${e.toString()}')));
      }
    }
  }

  Future<void> _rejectMeeting(P2PMeetingRequest request) async {
    try {
      final result = await _meetingService.rejectMeetingRequest(request.id);
      if (!mounted) return;

      if (result != null) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Meeting rejected')));
        _loadMeetingRequests();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error: ${e.toString()}')));
      }
    }
  }

  Widget _buildMeetingRequestTile(P2PMeetingRequest request) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColor.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Requester info
          Row(
            children: [
              CircleAvatar(
                backgroundColor: AppColor.primary.withOpacity(0.1),
                child: Text(
                  request.requester.name[0].toUpperCase(),
                  style: AppTypography.labelMedium.copyWith(
                    color: AppColor.primary,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      request.requester.name,
                      style: AppTypography.titleSmall.copyWith(
                        color: AppColor.textHeading,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (request.requester.companyName != null)
                      Text(
                        request.requester.companyName!,
                        style: AppTypography.bodySmall.copyWith(
                          color: AppColor.textSecondary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          // Meeting message
          if (request.message.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColor.primary.withOpacity(0.05),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  request.message,
                  style: AppTypography.bodySmall.copyWith(
                    color: AppColor.textPrimary,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          // Date, time and place
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.calendar_today,
                      size: 16,
                      color: AppColor.textSecondary,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '${request.formattedDate} at ${request.formattedTime}',
                      style: AppTypography.bodySmall.copyWith(
                        color: AppColor.textSecondary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(
                      Icons.location_on,
                      size: 16,
                      color: AppColor.textSecondary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        request.place,
                        style: AppTypography.bodySmall.copyWith(
                          color: AppColor.textSecondary,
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
          const SizedBox(height: 12),
          // Action buttons
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => _rejectMeeting(request),
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(color: AppColor.borderDark),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: Text(
                    'Reject',
                    style: AppTypography.labelMedium.copyWith(
                      color: AppColor.textPrimary,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  onPressed: () => _acceptMeeting(request),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColor.primary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: Text(
                    'Accept',
                    style: AppTypography.labelMedium.copyWith(
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColor.backgroundLight,
      appBar: SharedAppBar(
        backgroundColor: AppColor.background,
        elevation: 0,
        title: Text(
          'Meeting Requests',
          style: AppTypography.title.copyWith(color: AppColor.textHeading),
        ),
      ),
      body: _isLoading
          ? Center(child: CircularProgressIndicator(color: AppColor.primary))
          : _error != null
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Error loading requests',
                    style: AppTypography.titleSmall.copyWith(
                      color: AppColor.textHeading,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton.icon(
                    onPressed: _loadMeetingRequests,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Retry'),
                  ),
                ],
              ),
            )
          : _meetingRequests.isEmpty
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.inbox_outlined,
                    size: 64,
                    color: Colors.grey.shade400,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'No pending meeting requests',
                    style: AppTypography.titleSmall.copyWith(
                      color: AppColor.textHeading,
                    ),
                  ),
                ],
              ),
            )
          : RefreshIndicator(
              onRefresh: _loadMeetingRequests,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  ..._meetingRequests
                      .map((req) => _buildMeetingRequestTile(req))
                      .toList(),
                ],
              ),
            ),
    );
  }
}
