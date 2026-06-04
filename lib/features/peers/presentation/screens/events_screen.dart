import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:iconsax/iconsax.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:unity/shared_widgets/shared_app_bar.dart';
import 'package:unity/shared_widgets/app_snackbar.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/features/profile/presentation/bloc/profile_bloc.dart';
import 'package:unity/features/profile/presentation/bloc/profile_state.dart';
import 'package:unity/features/profile/presentation/screens/profile_screen.dart';
import 'package:unity/utils/media_url_utils.dart';
import 'package:unity/models/event_model.dart';
import 'package:unity/features/peers/presentation/bloc/events/event_bloc.dart';
import 'package:unity/features/peers/presentation/bloc/events/event_event.dart';
import 'package:unity/features/peers/presentation/bloc/events/event_state.dart';

// Split widgets
import 'package:unity/features/peers/presentation/widgets/events/event_loading_skeleton.dart';
import 'package:unity/features/peers/presentation/widgets/events/event_category_row.dart';
import 'package:unity/features/peers/presentation/widgets/events/event_dropdown_filters.dart';
import 'package:unity/features/peers/presentation/widgets/events/event_card.dart';
import 'package:unity/features/peers/presentation/screens/event_pass_screen.dart';
import 'package:unity/features/peers/presentation/widgets/events/cross_circle_reason_dialog.dart';

class EventsScreen extends StatefulWidget {
  final String? filterCircleId;
  final String? filterCircleName;

  const EventsScreen({
    super.key,
    this.filterCircleId,
    this.filterCircleName,
  });

  @override
  State<EventsScreen> createState() => _EventsScreenState();
}

class _EventsScreenState extends State<EventsScreen> {
  final TextEditingController _searchController = TextEditingController();
  bool _isSearching = false;
  String _selectedCategory = 'All';

  // Drop-down filters
  String _selectedFormat = 'All';
  String _selectedOpenTo = 'All';
  String _selectedDateRange = 'All';
  String _selectedTopic = 'All';

  final Set<String> _bookmarkedIds = {};

  String? _activeFilterCircleId;
  String? _activeFilterCircleName;

  @override
  void initState() {
    super.initState();
    _activeFilterCircleId = widget.filterCircleId;
    _activeFilterCircleName = widget.filterCircleName;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _openUrl(String urlString) async {
    final Uri url = Uri.parse(urlString);
    try {
      if (await canLaunchUrl(url)) {
        await launchUrl(url, mode: LaunchMode.externalApplication);
      } else {
        if (mounted) {
          AppSnackBar.showError(context, 'Could not open link: $urlString');
        }
      }
    } catch (e) {
      if (mounted) {
        AppSnackBar.showError(context, 'Error launching link: $e');
      }
    }
  }

  List<EventModel> _getFilteredEvents(List<EventModel> allEvents) {
    final now = DateTime.now();

    // 1. Filter out past/ended occurrences completely
    final activeEvents = allEvents.where((event) => event.endAt.isAfter(now)).toList();

    // 2. Apply standard user search & dropdown filters first
    final filteredOccurrences = activeEvents.where((event) {
      if (_activeFilterCircleId != null) {
        if (event.circle?.id != _activeFilterCircleId) return false;
      }

      if (_searchController.text.isNotEmpty) {
        final query = _searchController.text.toLowerCase();
        final matchesQuery =
            event.title.toLowerCase().contains(query) ||
            (event.locationText ?? '').toLowerCase().contains(query) ||
            (event.location?.venueName ?? '').toLowerCase().contains(query) ||
            (event.location?.city ?? '').toLowerCase().contains(query) ||
            (event.description ?? '').toLowerCase().contains(query) ||
            (event.circle?.name ?? '').toLowerCase().contains(query);
        if (!matchesQuery) return false;
      }

      if (_selectedCategory == 'My Events') {
        final isBookmarked = _bookmarkedIds.contains(event.occurrenceId);
        final isJoined = event.userRegistration?.isRegistered == true ||
            event.userRegistration?.status == 'pending';
        if (!isBookmarked && !isJoined) return false;
      } else if (_selectedCategory != 'All') {
        String scope = 'National';
        if (event.circle != null || event.eventType == 'circle_meeting') {
          scope = 'Circle';
        } else if (event.location?.state != null &&
            event.location!.state!.isNotEmpty) {
          final st = event.location!.state!.toLowerCase();
          if (st.contains('national') ||
              st.contains('india') ||
              st.contains('country')) {
            scope = 'National';
          } else if (event.location?.city != null &&
              event.location!.city!.isNotEmpty) {
            scope = 'City';
          } else {
            scope = 'State';
          }
        } else if (event.location?.city != null &&
            event.location!.city!.isNotEmpty) {
          scope = 'City';
        }

        if (scope.toLowerCase() != _selectedCategory.toLowerCase()) {
          return false;
        }
      }

      if (_selectedFormat != 'All') {
        final isVirtual =
            event.mode?.toLowerCase() == 'online' ||
            event.onlineMeetingUrl != null ||
            event.location == null;
        if (_selectedFormat == 'Virtual' && !isVirtual) return false;
        if (_selectedFormat == 'In-Person' && isVirtual) return false;
      }

      if (_selectedOpenTo != 'All') {
        final isMembersOnly =
            event.memberRegistrationEnabled &&
            !event.visitorRegistrationEnabled;
        if (_selectedOpenTo == 'Members Only' && !isMembersOnly) return false;
        if (_selectedOpenTo == 'Guests welcome' && isMembersOnly) return false;
      }

      if (_selectedTopic != 'All') {
        final topicLower = _selectedTopic.toLowerCase();
        final matchesTopic =
            event.title.toLowerCase().contains(topicLower) ||
            (event.description ?? '').toLowerCase().contains(topicLower) ||
            (event.circle?.name ?? '').toLowerCase().contains(topicLower);
        if (!matchesTopic) return false;
      }

      if (_selectedDateRange != 'All') {
        final today = DateTime(now.year, now.month, now.day);
        final start = event.startAt;
        final startDay = DateTime(start.year, start.month, start.day);

        switch (_selectedDateRange) {
          case 'Today':
            if (startDay != today) return false;
            break;
          case 'This Weekend':
            final daysUntilSaturday = DateTime.saturday - now.weekday;
            final saturday = today.add(Duration(days: daysUntilSaturday));
            final sunday = saturday.add(const Duration(days: 1));
            if (startDay != saturday && startDay != sunday) return false;
            break;
          case 'This Month':
            if (start.year != now.year || start.month != now.month) {
              return false;
            }
            break;
        }
      }

      return true;
    }).toList();

    // 3. Filter out repeating/recurring duplicate occurrences of the same eventId.
    // We only want to show the single nearest upcoming occurrence for each unique eventId.
    final Map<String, EventModel> nearestOccurrences = {};
    for (final event in filteredOccurrences) {
      final existing = nearestOccurrences[event.eventId];
      if (existing == null || event.startAt.isBefore(existing.startAt)) {
        nearestOccurrences[event.eventId] = event;
      }
    }

    return nearestOccurrences.values.toList();
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<EventBloc, EventBlocState>(
      listener: (context, state) {
        if (state is EventLoaded) {
          if (state.registrationSuccessMessage != null) {
            AppSnackBar.showSuccess(context, state.registrationSuccessMessage!);
          } else if (state.registrationErrorMessage != null) {
            AppSnackBar.showError(context, state.registrationErrorMessage!);
          }
          if (state.checkoutUrl != null && state.checkoutUrl!.isNotEmpty) {
            _openUrl(state.checkoutUrl!);
          }
        }
      },
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: _buildAppBar(),
        body: SafeArea(
          child: RefreshIndicator(
            onRefresh: () async {
              context.read<EventBloc>().add(
                    const FetchEventsEvent(forceRefresh: true),
                  );
            },
            color: AppColor.primary,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (_activeFilterCircleId != null)
                  _buildCircleFilterBanner()
                else ...[
                  EventCategoryRow(
                    selectedCategory: _selectedCategory,
                    onCategorySelected: (cat) => setState(() => _selectedCategory = cat),
                  ),
                  EventDropdownFilters(
                    selectedFormat: _selectedFormat,
                    selectedOpenTo: _selectedOpenTo,
                    selectedDateRange: _selectedDateRange,
                    selectedTopic: _selectedTopic,
                    onFormatChanged: (val) => setState(() => _selectedFormat = val),
                    onOpenToChanged: (val) => setState(() => _selectedOpenTo = val),
                    onDateRangeChanged: (val) => setState(() => _selectedDateRange = val),
                    onTopicChanged: (val) => setState(() => _selectedTopic = val),
                  ),
                ],
                const SizedBox(height: 8),
                Expanded(
                  child: BlocBuilder<EventBloc, EventBlocState>(
                    builder: (context, state) {
                      if (state is EventLoading) {
                        return const EventLoadingSkeleton();
                      } else if (state is EventLoaded) {
                        final filtered = _getFilteredEvents(state.events);
                        return _buildEventsList(filtered, state.isRegistering);
                      } else if (state is EventError) {
                        return _buildErrorState(state.message);
                      }
                      return const EventLoadingSkeleton();
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return SharedAppBar(
      backgroundColor: Colors.white,
      title: _isSearching
          ? Container(
              height: 40,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: const Color(0xFFF1F5F9),
                  width: 1.2,
                ),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                children: [
                  const Icon(Iconsax.search_normal_1, color: Colors.grey, size: 16),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _searchController,
                      autofocus: true,
                      style: const TextStyle(fontSize: 14, color: Color(0xFF1E293B)),
                      decoration: const InputDecoration(
                        hintText: 'Search events...',
                        border: InputBorder.none,
                        isDense: true,
                        contentPadding: EdgeInsets.symmetric(vertical: 8),
                      ),
                      onChanged: (value) => setState(() {}),
                    ),
                  ),
                  GestureDetector(
                    onTap: () {
                      setState(() {
                        _searchController.clear();
                        _isSearching = false;
                      });
                    },
                    child: const Icon(Icons.close, color: Colors.grey, size: 18),
                  ),
                ],
              ),
            )
          : Text(
              'Events',
              style: AppTypography.appBarTitle.withColor(AppColor.textPrimary),
            ),
      actions: _isSearching
          ? null
          : [
              IconButton(
                icon: const Icon(Iconsax.search_normal_1, color: Color(0xFF1F2937), size: 22),
                onPressed: () => setState(() => _isSearching = true),
              ),
              _buildAvatar(),
            ],
    );
  }

  Widget _buildAvatar() {
    return BlocBuilder<ProfileBloc, ProfileState>(
      builder: (context, state) {
        String avatarUrl = '';
        String name = 'Unity';
        if (state is ProfileSuccess) {
          avatarUrl = state.profile.avatar;
          name = state.profile.fullName;
        }
        final resolvedUrl = MediaUrlUtils.resolveMediaUrl(avatarUrl);
        final hasImage = resolvedUrl.isNotEmpty &&
            !resolvedUrl.contains('peersuser.png') &&
            (resolvedUrl.startsWith('http') || resolvedUrl.startsWith('assets/'));

        String initials = 'PK';
        if (name.isNotEmpty && name != 'Unity') {
          final parts = name.trim().split(RegExp(r'\s+'));
          initials = parts.length > 1
              ? (parts[0][0] + parts[parts.length - 1][0]).toUpperCase()
              : parts[0][0].toUpperCase();
        }

        return GestureDetector(
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const ProfileScreen(isOwnProfile: true),
              ),
            );
          },
          child: Container(
            margin: const EdgeInsets.only(right: 16, left: 8),
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColor.primary,
              shape: BoxShape.circle,
              image: hasImage
                  ? DecorationImage(
                      image: resolvedUrl.startsWith('http')
                          ? NetworkImage(resolvedUrl)
                          : AssetImage(resolvedUrl) as ImageProvider,
                      fit: BoxFit.cover,
                    )
                  : null,
            ),
            child: !hasImage
                ? Center(
                    child: Text(
                      initials,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  )
                : null,
          ),
        );
      },
    );
  }

  Widget _buildEventsList(List<EventModel> events, bool isRegisteringGlobal) {
    if (events.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Iconsax.calendar_2, size: 64, color: Color(0xFF9CA3AF)),
            const SizedBox(height: 16),
            const Text(
              'No Events Found',
              style: TextStyle(
                color: Color(0xFF4B5563),
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Try adjusting your search or filters.',
              style: TextStyle(color: Colors.grey.shade500, fontSize: 14),
            ),
          ],
        ),
      );
    }

    final profileState = context.read<ProfileBloc>().state;
    bool hasAnyCircle = false;
    List<dynamic> joinedCircles = [];
    if (profileState is ProfileSuccess) {
      joinedCircles = profileState.profile.joinedCircles;
      hasAnyCircle = joinedCircles.isNotEmpty;
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      itemCount: events.length,
      itemBuilder: (context, index) {
        final event = events[index];
        final isCirclePeer = event.circle != null &&
            joinedCircles.any(
              (c) => c.id.toString() == event.circle!.id.toString(),
            );

        return EventCard(
          event: event,
          isBookmarked: _bookmarkedIds.contains(event.occurrenceId),
          isRegisteringGlobal: isRegisteringGlobal,
          isCirclePeer: isCirclePeer,
          hasAnyCircle: hasAnyCircle,
          onBookmarkTap: () {
            setState(() {
              if (_bookmarkedIds.contains(event.occurrenceId)) {
                _bookmarkedIds.remove(event.occurrenceId);
                AppSnackBar.showInfo(context, 'Event removed from bookmarks.');
              } else {
                _bookmarkedIds.add(event.occurrenceId);
                AppSnackBar.showSuccess(context, 'Event added to bookmarks!');
              }
            });
          },
          onRegisterTap: () => _handleRegistrationTap(event, isCirclePeer),
          onShowQRCodeTap: () => _showQRCodeDialog(event),
          onCancelAttendanceTap: () {
            AppSnackBar.showInfo(context, "Response updated: You won't be attending.");
          },
          onOpenUrl: _openUrl,
        );
      },
    );
  }

  void _showQRCodeDialog(EventModel event) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => EventPassScreen(event: event),
      ),
    );
  }

  Widget _buildErrorState(String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 64, color: Color(0xFFEF4444)),
            const SizedBox(height: 16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Color(0xFF4B5563),
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () {
                context.read<EventBloc>().add(
                      const FetchEventsEvent(forceRefresh: true),
                    );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColor.primary,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: const Text('Try Again', style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }

  void _handleRegistrationTap(EventModel event, bool isCirclePeer) {
    final isCrossCircle = event.circle != null && !isCirclePeer;

    if (!isCrossCircle && !event.canRegister && event.canRegisterReason != null) {
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text('Registration Restricted'),
          content: Text(event.canRegisterReason!),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('OK', style: TextStyle(color: AppColor.primary)),
            ),
          ],
        ),
      );
      return;
    }

    if (isCrossCircle) {
      CrossCircleReasonDialog.show(
        context,
        eventTitle: event.title,
        onSubmit: (reason) {
          context.read<EventBloc>().add(
                RegisterForEventEvent(
                  occurrenceId: event.occurrenceId,
                  eventId: event.eventId,
                  isCrossCircle: true,
                  requestReason: reason,
                ),
              );
        },
      );
      return;
    }

    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text('Confirm RSVP'),
          content: Text(
            isCirclePeer
                ? 'Do you want to RSVP for free to "${event.title}" as a Circle Member?'
                : event.isPaid
                    ? 'Do you want to RSVP for "${event.title}"?\nTicket Price: ₹${event.ticketPrice}'
                    : 'Do you want to RSVP for "${event.title}"?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel', style: TextStyle(color: Colors.grey)),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(dialogContext);
                context.read<EventBloc>().add(
                      RegisterForEventEvent(
                        occurrenceId: event.occurrenceId,
                        eventId: event.eventId,
                        isCrossCircle: false,
                      ),
                    );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColor.primary,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: const Text('Confirm', style: TextStyle(color: Colors.white)),
            ),
          ],
        );
      },
    );
  }

  Widget _buildCircleFilterBanner() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppColor.primaryUltraLight.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColor.primary.withValues(alpha: 0.2),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          const Icon(
            Iconsax.activity,
            color: AppColor.primary,
            size: 20,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Circle Events Only',
                  style: AppTypography.captionSmall.copyWith(
                    color: AppColor.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _activeFilterCircleName ?? 'Selected Circle',
                  style: AppTypography.bodyMedium.bold.copyWith(
                    color: AppColor.textHeading,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: () {
              setState(() {
                _activeFilterCircleId = null;
                _activeFilterCircleName = null;
              });
            },
            icon: const Icon(
              Icons.close_rounded,
              color: AppColor.textSecondary,
              size: 20,
            ),
          ),
        ],
      ),
    );
  }
}
