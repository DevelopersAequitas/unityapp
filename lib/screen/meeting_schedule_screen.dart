import 'package:flutter/material.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/widgets/shared_app_bar.dart';
import 'package:unity/models/p2p_meeting_model.dart';
import 'package:unity/services/p2p_meeting_service.dart';
import 'package:unity/screen/peer_meeting_form_screen.dart';
import 'package:unity/services/auth_storage.dart';
import 'package:intl/intl.dart';

class MeetingScheduleScreen extends StatefulWidget {
  const MeetingScheduleScreen({super.key});

  @override
  State<MeetingScheduleScreen> createState() => _MeetingScheduleScreenState();
}

class _MeetingScheduleScreenState extends State<MeetingScheduleScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final P2PMeetingService _meetingService = P2PMeetingService();

  List<P2PMeetingRequest> _sentMeetings = [];
  List<P2PMeetingRequest> _receivedMeetings = [];
  List<P2PMeetingRequest> _historyMeetings = [];
  bool _isLoading = true;
  String? _errorMessage;
  String? _currentUserId;

  // Pagination state
  int _sentPage = 1;
  int _receivedPage = 1;
  int _historyPage = 1;
  bool _sentHasMore = true;
  bool _receivedHasMore = true;
  bool _historyHasMore = true;
  bool _isLoadingMore = false;

  // Track expanded/collapsed state for each meeting
  Map<String, bool> _expandedMeetings = {};

  // Track which history meetings came from sent vs received
  Map<String, bool> _historyIsSent = {};

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _getCurrentUserIdAndLoad();
  }

  Future<void> _getCurrentUserIdAndLoad() async {
    try {
      final authStorage = AuthStorage();
      final token = await authStorage.getToken();
      if (token != null && token.isNotEmpty) {
        // Try to get current user ID from auth
        // We'll extract it from the request data if available
      }
    } catch (e) {
      // Ignore
    }
    _loadMeetings();
  }

  /// Tries to extract current user ID from a meeting request
  /// First tries sent meetings (where requester = current user)
  /// Then tries received meetings (where invitee = current user)
  void _extractCurrentUserId(
    List<P2PMeetingRequest>? sentMeetings,
    List<P2PMeetingRequest>? receivedMeetings,
  ) {
    if (_currentUserId == null || _currentUserId!.isEmpty) {
      try {
        // First try to get from sent meetings (requester is current user)
        if (sentMeetings != null && sentMeetings.isNotEmpty) {
          final request = sentMeetings.first;
          if (request.requester.id.isNotEmpty) {
            _currentUserId = request.requester.id;
            return;
          }
        }

        // If no sent meetings, try received meetings (invitee is current user)
        if (receivedMeetings != null && receivedMeetings.isNotEmpty) {
          final request = receivedMeetings.first;
          if (request.invitee.id.isNotEmpty) {
            _currentUserId = request.invitee.id;
            return;
          }
        }
      } catch (e) {
        // Ignore
      }
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadMeetings() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      // Load sent meetings
      final sent = await _meetingService.getSentMeetingRequests();

      // Load pending (received) meetings
      final pending = await _meetingService.getPendingMeetingRequests();

      if (!mounted) return;

      // Separate received pending from history
      List<P2PMeetingRequest> received = [];
      List<P2PMeetingRequest> history = [];
      Map<String, bool> historyIsSent = {};

      if (sent != null) {
        // Add accepted/rejected sent meetings to history
        final sentHistory = sent.where((m) => m.status != 'pending').toList();
        history.addAll(sentHistory);
        // Mark these as sent
        for (var meeting in sentHistory) {
          historyIsSent[meeting.id] = true;
        }
      }

      if (pending != null) {
        received = pending;
        // Add accepted/rejected received meetings to history
        final receivedHistory = pending
            .where((m) => m.status != 'pending')
            .toList();
        history.addAll(receivedHistory);
        // Mark these as received (not sent)
        for (var meeting in receivedHistory) {
          historyIsSent[meeting.id] = false;
        }
      }

      setState(() {
        _sentMeetings = sent ?? [];
        _receivedMeetings = received;
        _historyMeetings = history;
        _historyIsSent = historyIsSent;
        _isLoading = false;
      });

      // Extract current user ID from the loaded meetings
      // Try sent meetings first, then received meetings
      _extractCurrentUserId(sent, received);
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = e.toString();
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
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Meeting accepted successfully')),
        );
        _loadMeetings();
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
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Meeting rejected successfully')),
        );
        _loadMeetings();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error: ${e.toString()}')));
      }
    }
  }

  Future<void> _endMeeting(P2PMeetingRequest request) async {
    try {
      // Determine which user to display (always show the OTHER user)
      // Check if invitee is current user - if yes, show requester
      P2PMeetingUser otherUser;

      if (_currentUserId != null &&
          _currentUserId!.isNotEmpty &&
          request.invitee.id == _currentUserId) {
        // Invitee is current user, so show requester
        otherUser = request.requester;
      } else if (_currentUserId != null &&
          _currentUserId!.isNotEmpty &&
          request.requester.id == _currentUserId) {
        // Requester is current user, so show invitee
        otherUser = request.invitee;
      } else {
        // Fallback: show invitee
        otherUser = request.invitee;
      }

      if (!mounted) return;

      // Navigate to PeerMeetingFormScreen with pre-filled data
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => PeerMeetingFormScreen(
            prefilledPeerName: otherUser.name,
            prefilledPeerId: otherUser.id,
            prefilledDate: request.scheduledAt,
            prefilledPlace: request.place,
          ),
        ),
      );

      // Refresh meetings after returning
      _loadMeetings();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error: ${e.toString()}')));
      }
    }
  }

  Widget _buildMeetingCard(
    P2PMeetingRequest request,
    bool showActions, {
    required bool isSentList,
  }) {
    // Determine which user to display (always show the OTHER user)
    // Check if invitee is current user - if yes, show requester
    // Otherwise show invitee
    P2PMeetingUser otherUser;

    if (_currentUserId != null &&
        _currentUserId!.isNotEmpty &&
        request.invitee.id == _currentUserId) {
      // Invitee is current user, so show requester (the other user)
      otherUser = request.requester;
    } else if (_currentUserId != null &&
        _currentUserId!.isNotEmpty &&
        request.requester.id == _currentUserId) {
      // Requester is current user, so show invitee (the other user)
      otherUser = request.invitee;
    } else {
      // Fallback to tab-based logic if current user ID not available
      otherUser = isSentList ? request.invitee : request.requester;
    }

    final isSent = isSentList;
    final isExpanded = _expandedMeetings[request.id] ?? false;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColor.cardBorder),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Collapsed Header - Clickable
          GestureDetector(
            onTap: () {
              setState(() {
                _expandedMeetings[request.id] = !isExpanded;
              });
            },
            child: Container(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  // Avatar with initial or profile image
                  CircleAvatar(
                    backgroundColor: AppColor.primary.withOpacity(0.1),
                    radius: 24,
                    child: Text(
                      otherUser.name[0].toUpperCase(),
                      style: AppTypography.titleSmall.copyWith(
                        color: AppColor.primary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  // Name and Company (main info)
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          otherUser.name,
                          style: AppTypography.titleSmall.copyWith(
                            color: AppColor.textHeading,
                            fontWeight: FontWeight.w600,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (otherUser.companyName != null &&
                            otherUser.companyName!.isNotEmpty)
                          Text(
                            otherUser.companyName!,
                            style: AppTypography.bodySmall.copyWith(
                              color: AppColor.textSecondary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                      ],
                    ),
                  ),
                  // Status badge
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: request.status == 'accepted'
                          ? AppColor.success.withOpacity(0.15)
                          : request.status == 'rejected'
                          ? AppColor.error.withOpacity(0.15)
                          : AppColor.primary.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      request.status.toUpperCase(),
                      style: AppTypography.bodySmall.copyWith(
                        color: request.status == 'accepted'
                            ? AppColor.success
                            : request.status == 'rejected'
                            ? AppColor.error
                            : AppColor.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  // Expand/Collapse Icon
                  Icon(
                    isExpanded ? Icons.expand_less : Icons.expand_more,
                    color: AppColor.textSecondary,
                  ),
                ],
              ),
            ),
          ),
          // Expanded Content
          if (isExpanded) ...[
            Divider(height: 1, thickness: 1, color: AppColor.cardBorder),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Meeting details
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColor.backgroundLight,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: AppColor.primary.withOpacity(0.1),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Message
                        if (request.message.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Text(
                              request.message,
                              style: AppTypography.bodySmall.copyWith(
                                color: AppColor.textPrimary,
                                height: 1.4,
                              ),
                            ),
                          ),
                        // Date and Time
                        Row(
                          children: [
                            const Icon(
                              Icons.calendar_today,
                              size: 16,
                              color: AppColor.primary,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              '${request.formattedDate} at ${request.formattedTime}',
                              style: AppTypography.bodySmall.copyWith(
                                color: AppColor.textPrimary,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        // Place
                        Row(
                          children: [
                            const Icon(
                              Icons.location_on,
                              size: 16,
                              color: AppColor.primary,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                request.place,
                                style: AppTypography.bodySmall.copyWith(
                                  color: AppColor.textPrimary,
                                  fontWeight: FontWeight.w500,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  // Meta information
                  Row(
                    children: [
                      Text(
                        isSent ? 'Sent on' : 'Received on',
                        style: AppTypography.bodySmall.copyWith(
                          color: AppColor.textSecondary,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        DateFormat('dd MMM, yyyy').format(request.createdAt),
                        style: AppTypography.bodySmall.copyWith(
                          color: AppColor.textSecondary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (request.respondedAt != null) ...[
                        const Spacer(),
                        Text(
                          'Responded: ${DateFormat('dd MMM').format(request.respondedAt!)}',
                          style: AppTypography.bodySmall.copyWith(
                            color: AppColor.textSecondary,
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 12),
                  // Action buttons
                  if (showActions && request.status == 'pending')
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => _rejectMeeting(request),
                            icon: const Icon(Icons.close, size: 18),
                            label: const Text('Reject'),
                            style: OutlinedButton.styleFrom(
                              side: BorderSide(color: AppColor.error),
                              foregroundColor: AppColor.error,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () => _acceptMeeting(request),
                            icon: const Icon(Icons.check, size: 18),
                            label: const Text('Accept'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColor.success,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                          ),
                        ),
                      ],
                    )
                  // End Meeting button for accepted meetings (both sent and received)
                  else if (request.status == 'accepted')
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: () => _endMeeting(request),
                        icon: const Icon(Icons.flag, size: 18),
                        label: const Text('End Meeting'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColor.primary,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildTabContent(
    List<P2PMeetingRequest> meetings,
    String tabName, {
    bool showActions = false,
  }) {
    if (_isLoading) {
      return Center(
        child: CircularProgressIndicator(
          color: AppColor.primary,
          strokeWidth: 2.5,
        ),
      );
    }

    if (_errorMessage != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.error_outline,
              size: 64,
              color: AppColor.error.withOpacity(0.3),
            ),
            const SizedBox(height: 16),
            Text(
              'Error Loading Meetings',
              style: AppTypography.titleSmall.copyWith(
                color: AppColor.textHeading,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _errorMessage!,
              style: AppTypography.bodySmall.copyWith(
                color: AppColor.textSecondary,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: _loadMeetings,
              icon: const Icon(Icons.refresh),
              label: const Text('Retry'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColor.primary,
              ),
            ),
          ],
        ),
      );
    }

    if (meetings.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.calendar_today_outlined,
              size: 64,
              color: Colors.grey.shade300,
            ),
            const SizedBox(height: 16),
            Text(
              'No $tabName Meetings',
              style: AppTypography.titleSmall.copyWith(
                color: AppColor.textHeading,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'You have no $tabName meetings to display',
              style: AppTypography.bodySmall.copyWith(
                color: AppColor.textSecondary,
              ),
            ),
          ],
        ),
      );
    }

    // Determine if this tab has more items to load
    bool hasMore = false;
    if (tabName == 'sent') {
      hasMore = _sentHasMore;
    } else if (tabName == 'received') {
      hasMore = _receivedHasMore;
    } else if (tabName == 'history') {
      hasMore = _historyHasMore;
    }

    return RefreshIndicator(
      onRefresh: () async {
        // Reset pagination when refreshing
        _sentPage = 1;
        _receivedPage = 1;
        _historyPage = 1;
        _sentHasMore = true;
        _receivedHasMore = true;
        _historyHasMore = true;
        await _loadMeetings();
      },
      color: AppColor.primary,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: hasMore && !_isLoadingMore
            ? meetings.length + 1
            : meetings.length,
        itemBuilder: (context, index) {
          // Show "Load More" button at the end if there are more items
          if (index == meetings.length) {
            return _buildLoadMoreButton(tabName);
          }

          final meeting = meetings[index];
          // For history tab, use the tracked isSent value
          final isSentList = tabName == 'sent'
              ? true
              : (tabName == 'history'
                    ? (_historyIsSent[meeting.id] ?? true)
                    : false);

          // Preload more when near end of list (auto-pagination)
          if (index == meetings.length - 5 && hasMore && !_isLoadingMore) {
            _loadMoreMeetings(tabName);
          }

          return _buildMeetingCard(
            meeting,
            showActions,
            isSentList: isSentList,
          );
        },
      ),
    );
  }

  Widget _buildLoadMoreButton(String tabName) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: _isLoadingMore
          ? const Center(
              child: SizedBox(
                height: 40,
                width: 40,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            )
          : Center(
              child: ElevatedButton(
                onPressed: () => _loadMoreMeetings(tabName),
                child: const Text('Load More Meetings'),
              ),
            ),
    );
  }

  Future<void> _loadMoreMeetings(String tabName) async {
    if (_isLoadingMore) return;

    setState(() {
      _isLoadingMore = true;
    });

    try {
      if (tabName == 'sent') {
        _sentPage++;
        final sent = await _meetingService.getSentMeetingRequests(
          page: _sentPage,
        );
        if (sent != null && sent.isNotEmpty) {
          setState(() {
            _sentMeetings.addAll(sent);
            _sentHasMore =
                sent.length == 20; // If we got 20, there might be more
          });
        } else {
          setState(() {
            _sentHasMore = false;
          });
        }
      } else if (tabName == 'received') {
        _receivedPage++;
        final pending = await _meetingService.getPendingMeetingRequests(
          page: _receivedPage,
        );
        if (pending != null && pending.isNotEmpty) {
          setState(() {
            _receivedMeetings.addAll(pending);
            _receivedHasMore = pending.length == 20;
          });
        } else {
          setState(() {
            _receivedHasMore = false;
          });
        }
      } else if (tabName == 'history') {
        _historyPage++;
        // For history, we need to reload all data to get new history items
        // This is a limitation of the current API - a better approach would be
        // to have dedicated history endpoints with pagination
        _loadMeetings();
        return;
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading more: ${e.toString()}')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingMore = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColor.backgroundLight,
      appBar: SharedAppBar(
        backgroundColor: AppColor.background,
        elevation: 0,
        title: Text(
          'Meeting Schedule',
          style: AppTypography.title.copyWith(
            color: AppColor.textHeading,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: Column(
        children: [
          // Tab bar
          Material(
            color: Colors.white,
            elevation: 1,
            child: TabBar(
              controller: _tabController,
              labelColor: AppColor.primary,
              unselectedLabelColor: AppColor.textSecondary,
              indicatorColor: AppColor.primary,
              indicatorWeight: 3,
              labelStyle: AppTypography.labelMedium.copyWith(
                fontWeight: FontWeight.w600,
              ),
              unselectedLabelStyle: AppTypography.labelMedium,
              tabs: const [
                Tab(text: 'Sent', icon: Icon(Icons.send, size: 18)),
                Tab(text: 'Received', icon: Icon(Icons.mail_outline, size: 18)),
                Tab(text: 'History', icon: Icon(Icons.history, size: 18)),
              ],
            ),
          ),
          // Tab content
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildTabContent(_sentMeetings, 'sent', showActions: false),
                _buildTabContent(
                  _receivedMeetings,
                  'received',
                  showActions: true,
                ),
                _buildTabContent(
                  _historyMeetings,
                  'history',
                  showActions: false,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
