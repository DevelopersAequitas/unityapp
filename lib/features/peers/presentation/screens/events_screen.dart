import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:iconsax/iconsax.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:url_launcher/url_launcher.dart';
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

class EventsScreen extends StatefulWidget {
  const EventsScreen({super.key});

  @override
  State<EventsScreen> createState() => _EventsScreenState();
}

class _EventsScreenState extends State<EventsScreen> {
  final TextEditingController _searchController = TextEditingController();
  bool _isSearching = false;
  String _selectedCategory = 'All'; // All, My Events, Circle, City, State, National

  // Drop-down filters
  String _selectedFormat = 'All';
  String _selectedOpenTo = 'All';
  String _selectedDateRange = 'All';
  String _selectedTopic = 'All';

  // Bookmarks tracked locally
  final Set<String> _bookmarkedIds = {};

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  /// Opens URLs safely (Google Maps, Checkout page, Zoom meeting links, Zoho Forms)
  Future<void> _openUrl(String urlString) async {
    final Uri url = Uri.parse(urlString);
    try {
      if (await canLaunchUrl(url)) {
        await launchUrl(url, mode: LaunchMode.externalApplication);
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Could not open link: $urlString'),
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error launching link: $e'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  List<EventModel> _getFilteredEvents(List<EventModel> allEvents) {
    return allEvents.where((event) {
      // 1. Search Query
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

      // 2. Category Filter (All, My Events, Circle, City, State, National)
      if (_selectedCategory == 'My Events') {
        final isBookmarked = _bookmarkedIds.contains(event.occurrenceId);
        final isJoined = event.userRegistration?.isRegistered == true;
        if (!isBookmarked && !isJoined) return false;
      } else if (_selectedCategory != 'All') {
        // Dynamically deduce event scope
        String scope = 'National';
        if (event.circle != null || event.eventType == 'circle_meeting') {
          scope = 'Circle';
        } else if (event.location?.state != null && event.location!.state!.isNotEmpty) {
          final st = event.location!.state!.toLowerCase();
          if (st.contains('national') || st.contains('india') || st.contains('country')) {
            scope = 'National';
          } else if (event.location?.city != null && event.location!.city!.isNotEmpty) {
            scope = 'City';
          } else {
            scope = 'State';
          }
        } else if (event.location?.city != null && event.location!.city!.isNotEmpty) {
          scope = 'City';
        }

        if (scope.toLowerCase() != _selectedCategory.toLowerCase()) {
          return false;
        }
      }

      // 3. Format Dropdown (VIRTUAL, IN-PERSON)
      if (_selectedFormat != 'All') {
        final isVirtual = event.mode?.toLowerCase() == 'online' || event.onlineMeetingUrl != null || event.location == null;
        if (_selectedFormat == 'Virtual' && !isVirtual) return false;
        if (_selectedFormat == 'In-Person' && isVirtual) return false;
      }

      // 4. Open To Filter
      if (_selectedOpenTo != 'All') {
        final isMembersOnly = event.memberRegistrationEnabled && !event.visitorRegistrationEnabled;
        if (_selectedOpenTo == 'Members Only' && !isMembersOnly) return false;
        if (_selectedOpenTo == 'Guests welcome' && isMembersOnly) return false;
      }

      // 5. Topic Filter
      if (_selectedTopic != 'All') {
        final topicLower = _selectedTopic.toLowerCase();
        final matchesTopic =
            event.title.toLowerCase().contains(topicLower) ||
            (event.description ?? '').toLowerCase().contains(topicLower) ||
            (event.circle?.name ?? '').toLowerCase().contains(topicLower);
        if (!matchesTopic) return false;
      }

      // 6. Date Range Filter
      if (_selectedDateRange != 'All') {
        final now = DateTime.now();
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
            if (start.year != now.year || start.month != now.month) return false;
            break;
        }
      }

      return true;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<EventBloc, EventBlocState>(
      listener: (context, state) {
        if (state is EventLoaded) {
          if (state.registrationSuccessMessage != null) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.registrationSuccessMessage!),
                backgroundColor: const Color(0xFF10B981),
                behavior: SnackBarBehavior.floating,
              ),
            );
          } else if (state.registrationErrorMessage != null) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.registrationErrorMessage!),
                backgroundColor: const Color(0xFFEF4444),
                behavior: SnackBarBehavior.floating,
              ),
            );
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
              context.read<EventBloc>().add(const FetchEventsEvent(forceRefresh: true));
            },
            color: const Color(0xFF4F46E5),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildCategoryRow(),
                _buildDropdownFilterRow(),
                const SizedBox(height: 8),
                Expanded(
                  child: BlocBuilder<EventBloc, EventBlocState>(
                    builder: (context, state) {
                      if (state is EventLoading) {
                        return _buildLoadingSkeleton();
                      } else if (state is EventLoaded) {
                        final filtered = _getFilteredEvents(state.events);
                        return _buildEventsList(filtered, state.isRegistering);
                      } else if (state is EventError) {
                        return _buildErrorState(state.message);
                      }
                      return _buildLoadingSkeleton();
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
    return AppBar(
      backgroundColor: Colors.white,
      elevation: 0,
      scrolledUnderElevation: 0,
      automaticallyImplyLeading: true,
      leading: IconButton(
        icon: const Icon(
          Icons.arrow_back_ios_new,
          color: Color(0xFF1E293B),
          size: 20,
        ),
        onPressed: () => Navigator.pop(context),
      ),
      title: _isSearching
          ? Container(
              height: 40,
              decoration: BoxDecoration(
                color: const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(12),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                children: [
                  const Icon(
                    Iconsax.search_normal_1,
                    color: Colors.grey,
                    size: 16,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _searchController,
                      autofocus: true,
                      style: const TextStyle(
                        fontSize: 14,
                        color: Color(0xFF1E293B),
                      ),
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
                    child: const Icon(
                      Icons.close,
                      color: Colors.grey,
                      size: 18,
                    ),
                  ),
                ],
              ),
            )
          : const Text(
              'Events',
              style: TextStyle(
                color: Color(0xFF1F2937),
                fontSize: 28,
                fontWeight: FontWeight.bold,
                letterSpacing: -0.5,
              ),
            ),
      actions: _isSearching
          ? null
          : [
              IconButton(
                icon: const Icon(
                  Iconsax.search_normal_1,
                  color: Color(0xFF1F2937),
                  size: 22,
                ),
                onPressed: () {
                  setState(() {
                    _isSearching = true;
                  });
                },
              ),
              BlocBuilder<ProfileBloc, ProfileState>(
                builder: (context, state) {
                  String avatarUrl = '';
                  String name = 'Unity';
                  if (state is ProfileSuccess) {
                    avatarUrl = state.profile.avatar;
                    name = state.profile.fullName;
                  }
                  final resolvedUrl = MediaUrlUtils.resolveMediaUrl(avatarUrl);
                  final hasImage =
                      resolvedUrl.isNotEmpty &&
                      !resolvedUrl.contains('peersuser.png') &&
                      (resolvedUrl.startsWith('http') ||
                          resolvedUrl.startsWith('assets/'));

                  String initials = 'PK';
                  if (name.isNotEmpty && name != 'Unity') {
                    final parts = name.trim().split(RegExp(r'\s+'));
                    if (parts.length > 1) {
                      initials = (parts[0][0] + parts[parts.length - 1][0])
                          .toUpperCase();
                    } else {
                      initials = parts[0][0].toUpperCase();
                    }
                  }

                  return GestureDetector(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) =>
                              const ProfileScreen(isOwnProfile: true),
                        ),
                      );
                    },
                    child: Container(
                      margin: const EdgeInsets.only(right: 16, left: 8),
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: const Color(0xFF6366F1),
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
              ),
            ],
    );
  }

  Widget _buildCategoryRow() {
    final categories = [
      'All',
      'My Events',
      'Circle',
      'City',
      'State',
      'National',
    ];
    return Container(
      height: 48,
      margin: const EdgeInsets.symmetric(vertical: 8),
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: categories.length,
        itemBuilder: (context, index) {
          final cat = categories[index];
          final isSelected = _selectedCategory == cat;
          return Padding(
            padding: const EdgeInsets.only(right: 8.0),
            child: ChoiceChip(
              label: Text(
                cat,
                style: TextStyle(
                  color: isSelected ? Colors.white : const Color(0xFF6B7280),
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                ),
              ),
              selected: isSelected,
              onSelected: (selected) {
                if (selected) {
                  setState(() {
                    _selectedCategory = cat;
                  });
                }
              },
              selectedColor: const Color(0xFF4F46E5),
              disabledColor: Colors.transparent,
              backgroundColor: const Color(0xFFF3F4F6),
              elevation: 0,
              pressElevation: 0,
              shadowColor: Colors.transparent,
              selectedShadowColor: Colors.transparent,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: BorderSide.none,
              ),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              showCheckmark: false,
            ),
          );
        },
      ),
    );
  }

  Widget _buildDropdownFilterRow() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Row(
        children: [
          _buildDropdownChip(
            label: 'Format',
            selectedValue: _selectedFormat,
            items: ['All', 'Virtual', 'In-Person'],
            onChanged: (val) {
              setState(() {
                _selectedFormat = val;
              });
            },
          ),
          const SizedBox(width: 8),
          _buildDropdownChip(
            label: 'Open To',
            selectedValue: _selectedOpenTo,
            items: ['All', 'Members Only', 'Guests welcome'],
            onChanged: (val) {
              setState(() {
                _selectedOpenTo = val;
              });
            },
          ),
          const SizedBox(width: 8),
          _buildDropdownChip(
            label: 'Date Range',
            selectedValue: _selectedDateRange,
            items: ['All', 'Today', 'This Weekend', 'This Month'],
            onChanged: (val) {
              setState(() {
                _selectedDateRange = val;
              });
            },
          ),
          const SizedBox(width: 8),
          _buildDropdownChip(
            label: 'Topic',
            selectedValue: _selectedTopic,
            items: ['All', 'Tech', 'Gala', 'AI', 'Product'],
            onChanged: (val) {
              setState(() {
                _selectedTopic = val;
              });
            },
          ),
        ],
      ),
    );
  }

  Widget _buildDropdownChip({
    required String label,
    required String selectedValue,
    required List<String> items,
    required ValueChanged<String> onChanged,
  }) {
    final displayLabel = selectedValue == 'All' ? label : selectedValue;
    final isCustom = selectedValue != 'All';

    return PopupMenuButton<String>(
      onSelected: onChanged,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      itemBuilder: (context) {
        return items.map((item) {
          return PopupMenuItem<String>(
            value: item,
            child: Text(
              item,
              style: TextStyle(
                fontWeight: item == selectedValue
                    ? FontWeight.bold
                    : FontWeight.normal,
                color: item == selectedValue
                    ? const Color(0xFF4F46E5)
                    : const Color(0xFF1E293B),
              ),
            ),
          );
        }).toList();
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isCustom ? const Color(0xFF4F46E5) : const Color(0xFFE5E7EB),
            width: isCustom ? 1.5 : 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              displayLabel,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: isCustom
                    ? const Color(0xFF4F46E5)
                    : const Color(0xFF4B5563),
              ),
            ),
            const SizedBox(width: 4),
            Icon(
              Icons.keyboard_arrow_down,
              size: 16,
              color: isCustom
                  ? const Color(0xFF4F46E5)
                  : const Color(0xFF6B7280),
            ),
          ],
        ),
      ),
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

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      itemCount: events.length,
      itemBuilder: (context, index) {
        return _buildEventCard(events[index], isRegisteringGlobal);
      },
    );
  }

  Widget _buildEventCard(EventModel event, bool isRegisteringGlobal) {
    final isBookmarked = _bookmarkedIds.contains(event.occurrenceId);
    final isRegistered = event.userRegistration?.isRegistered == true;
    final isOnline = event.mode?.toLowerCase() == 'online' || event.onlineMeetingUrl != null || event.location == null;
    final now = DateTime.now();
    final isLive = now.isAfter(event.startAt) && now.isBefore(event.endAt);
    final tag = isOnline ? 'VIRTUAL' : 'IN-PERSON';

    // Compute membership states
    final profileState = context.read<ProfileBloc>().state;
    bool isCirclePeer = false;
    bool hasAnyCircle = false;
    if (profileState is ProfileSuccess) {
      final joinedCircles = profileState.profile.joinedCircles;
      hasAnyCircle = joinedCircles.isNotEmpty;
      if (event.circle != null) {
        isCirclePeer = joinedCircles.any(
          (c) => c.id.toString() == event.circle!.id.toString(),
        );
      }
    }

    // Premium dynamic color styling
    final Color tagBgColor = isOnline ? const Color(0xFFEEF2FF) : const Color(0xFFF0FDF4);
    final Color tagTextColor = isOnline ? const Color(0xFF6366F1) : const Color(0xFF16A34A);

    return Container(
      margin: const EdgeInsets.only(bottom: 24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
        border: Border.all(color: const Color(0xFFF1F5F9), width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Event Image
          ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            child: AspectRatio(
              aspectRatio: 1.8,
              child: CachedNetworkImage(
                imageUrl: event.resolvedImageUrl,
                fit: BoxFit.cover,
                placeholder: (context, url) => Container(
                  color: const Color(0xFFF8FAFF),
                  child: const Center(
                    child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF4F46E5)),
                  ),
                ),
                errorWidget: (context, url, error) => Container(
                  color: const Color(0xFFEEF2FF),
                  child: const Icon(
                    Iconsax.image,
                    color: Color(0xFF6366F1),
                    size: 40,
                  ),
                ),
              ),
            ),
          ),

          // Event Content
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Circle context header (if belongs to circle and is different from the event title)
                if (event.circle != null && event.circle!.name.trim().toLowerCase() != event.title.trim().toLowerCase()) ...[
                  Row(
                    children: [
                      const Icon(Iconsax.activity, size: 14, color: Color(0xFF6366F1)),
                      const SizedBox(width: 4),
                      Text(
                        event.circle!.name,
                        style: const TextStyle(
                          color: Color(0xFF6366F1),
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                ],

                // Tags and Bookmark Row
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        // Tag (VIRTUAL / IN-PERSON)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: tagBgColor,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            tag,
                            style: TextStyle(
                              color: tagTextColor,
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),

                        // Ticket pricing / Free Tag
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: event.isPaid ? const Color(0xFFFFF7ED) : const Color(0xFFF0FDF4),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            event.isPaid ? 'PAID • ₹${event.ticketPrice}' : 'FREE ENTRY',
                            style: TextStyle(
                              color: event.isPaid ? const Color(0xFFD97706) : const Color(0xFF16A34A),
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),

                        // Live / Status indicator
                        if (isLive)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFEF2F2),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Row(
                              children: [
                                _buildPulseDot(),
                                const SizedBox(width: 4),
                                const Text(
                                  'Live Now',
                                  style: TextStyle(
                                    color: Color(0xFFEF4444),
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          )
                        else
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF3F4F6),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Text(
                              'Upcoming',
                              style: TextStyle(
                                color: Color(0xFF4B5563),
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                      ],
                    ),

                    // Bookmark Button
                    GestureDetector(
                      onTap: () {
                        setState(() {
                          if (_bookmarkedIds.contains(event.occurrenceId)) {
                            _bookmarkedIds.remove(event.occurrenceId);
                          } else {
                            _bookmarkedIds.add(event.occurrenceId);
                          }
                        });
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              _bookmarkedIds.contains(event.occurrenceId)
                                  ? 'Event added to bookmarks!'
                                  : 'Event removed from bookmarks.',
                            ),
                            duration: const Duration(seconds: 1),
                            behavior: SnackBarBehavior.floating,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                        );
                      },
                      child: Icon(
                        _bookmarkedIds.contains(event.occurrenceId)
                            ? Icons.bookmark
                            : Icons.bookmark_outline,
                        color: _bookmarkedIds.contains(event.occurrenceId)
                            ? const Color(0xFF6366F1)
                            : const Color(0xFF9CA3AF),
                        size: 24,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Event Title
                Text(
                  event.title,
                  style: const TextStyle(
                    color: Color(0xFF111827),
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 12),

                // Location Row with clickable Google Maps URL
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Iconsax.location5,
                      color: Color(0xFF9CA3AF),
                      size: 16,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: InkWell(
                        onTap: () {
                          if (event.location?.googleMapsUrl != null) {
                            _openUrl(event.location!.googleMapsUrl!);
                          }
                        },
                        child: Text(
                          event.locationText ?? event.location?.text ?? (isOnline ? 'Online' : 'In-Person'),
                          style: TextStyle(
                            color: event.location?.googleMapsUrl != null
                                ? const Color(0xFF4F46E5)
                                : const Color(0xFF6B7280),
                            fontSize: 14,
                            decoration: event.location?.googleMapsUrl != null
                                ? TextDecoration.underline
                                : TextDecoration.none,
                          ),
                        ),
                      ),
                    ),
                    if (event.location?.googleMapsUrl != null) ...[
                      const SizedBox(width: 6),
                      GestureDetector(
                        onTap: () => _openUrl(event.location!.googleMapsUrl!),
                        child: const Icon(
                          Iconsax.map_1,
                          color: Color(0xFF4F46E5),
                          size: 16,
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 8),

                // Time Row
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Iconsax.clock5,
                      color: Color(0xFF9CA3AF),
                      size: 16,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '${event.displayDate} · ${event.displayTime}',
                        style: const TextStyle(
                          color: Color(0xFF6B7280),
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Audience/Description text
                if (event.description != null && event.description!.isNotEmpty) ...[
                  Text(
                    event.description!,
                    style: const TextStyle(
                      color: Color(0xFF94A3B8),
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 8),
                ],



                // CTA Button Section
                SizedBox(
                  width: double.infinity,
                  child: _buildCTAButton(event, isRegisteringGlobal, isLive, isRegistered, isCirclePeer, hasAnyCircle),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showQRCodeDialog(EventModel event) {
    showDialog(
      context: context,
      builder: (context) {
        final qrUrl = event.userRegistration?.qrCodeUrl;
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          title: Center(
            child: Text(
              event.title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Show this QR code at the reception desk to check in.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Color(0xFF64748B), fontSize: 13),
              ),
              const SizedBox(height: 24),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: qrUrl != null && qrUrl.isNotEmpty
                    ? CachedNetworkImage(
                        imageUrl: qrUrl,
                        height: 200,
                        width: 200,
                        placeholder: (context, url) => const SizedBox(
                          height: 200,
                          width: 200,
                          child: Center(child: CircularProgressIndicator(color: Color(0xFF00B574))),
                        ),
                        errorWidget: (context, url, error) => const Icon(
                          Icons.qr_code_2,
                          size: 200,
                          color: Color(0xFF00B574),
                        ),
                      )
                    : const Icon(
                        Icons.qr_code_2,
                        size: 200,
                        color: Color(0xFF00B574),
                      ),
              ),
              const SizedBox(height: 16),
              Text(
                'Occurrence ID: ${event.occurrenceId.substring(0, 8)}...',
                style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 11, fontFamily: 'Courier'),
              ),
            ],
          ),
          actions: [
            Center(
              child: ElevatedButton(
                onPressed: () => Navigator.pop(context),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF00B574),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                ),
                child: const Text('Close', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildCTAButton(
    EventModel event,
    bool isRegisteringGlobal,
    bool isLive,
    bool isRegistered,
    bool isCirclePeer,
    bool hasAnyCircle,
  ) {
    if (isRegisteringGlobal) {
      return ElevatedButton(
        onPressed: null,
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF1E293B),
          padding: const EdgeInsets.symmetric(vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
        child: const Center(
          child: SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
          ),
        ),
      );
    }

    final hasCheckoutUrl = event.userRegistration?.checkoutUrl != null && event.userRegistration!.checkoutUrl!.isNotEmpty;
    final isPendingPayment = event.userRegistration?.status == 'pending_payment' || event.userRegistration?.paymentStatus == 'pending';

    // 1. Same Circle Peer Flow (User is a member of the event's circle)
    if (isCirclePeer) {
      if (isRegistered) {
        // Show View QR Code if attending (Image 3)
        return ElevatedButton.icon(
          onPressed: () => _showQRCodeDialog(event),
          icon: const Icon(Icons.check_circle_outline, color: Colors.white, size: 18),
          label: const Text('View QR Code', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF00B574), // Green #00B574
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            elevation: 0,
          ),
        );
      } else {
        // Show I'm Attending & Can't Make It side-by-side (Image 2)
        return Row(
          children: [
            Expanded(
              flex: 5,
              child: ElevatedButton(
                onPressed: () => _handleRegistrationTap(event),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF00B574), // Green #00B574
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  elevation: 0,
                ),
                child: const Text(
                  "I'm Attending",
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 4,
              child: ElevatedButton(
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text("Response updated: You won't be attending."),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFF1F5F9), // Light grey
                  foregroundColor: const Color(0xFF334155),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  elevation: 0,
                  side: const BorderSide(color: Color(0xFFE2E8F0)),
                ),
                child: const Text(
                  "Can't Make It",
                  style: TextStyle(color: Color(0xFF334155), fontWeight: FontWeight.w600, fontSize: 15),
                ),
              ),
            ),
          ],
        );
      }
    }


    // 3. Unity Peer / Non-Circle Event Flow / General Free Peer
    if (isRegistered) {
      // Registered and Live: Direct action to launch meeting (Image 1)
      if (isLive && event.onlineMeetingUrl != null) {
        return ElevatedButton.icon(
          onPressed: () => _openUrl(event.onlineMeetingUrl!),
          icon: const Icon(Icons.sensors, color: Colors.white, size: 18),
          label: const Text('Join Now — Live', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFFFF3333), // Red #FF3333
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            elevation: 0,
          ),
        );
      }

      // Registered but payment pending: Show complete payment button
      if (isPendingPayment && (hasCheckoutUrl || event.zohoFormUrl != null)) {
        return ElevatedButton.icon(
          onPressed: () => _openUrl(hasCheckoutUrl ? event.userRegistration!.checkoutUrl! : event.zohoFormUrl!),
          icon: const Icon(Icons.payment, color: Colors.white, size: 18),
          label: const Text('Complete Payment', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFFF59E0B), // Amber color
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            elevation: 0,
          ),
        );
      }

      // Registered successfully (Static or QR Code depending on checkin status)
      if (event.qrCheckinEnabled) {
        return ElevatedButton.icon(
          onPressed: () => _showQRCodeDialog(event),
          icon: const Icon(Icons.check_circle_outline, color: Colors.white, size: 18),
          label: const Text('View QR Code', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF00B574),
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            elevation: 0,
          ),
        );
      } else {
        return ElevatedButton.icon(
          onPressed: null,
          icon: const Icon(Icons.check_circle_outline, color: Colors.white, size: 18),
          label: const Text('Registered', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF10B981), // Green
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            elevation: 0,
          ),
        );
      }
    }

    // Default Action: Book Now (Countdown visible ONLY if the user has circle memberships)
    if (event.availableSeats != null && event.availableSeats! > 0 && hasAnyCircle) {
      return ElevatedButton(
        onPressed: () => _handleRegistrationTap(event),
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFFFF9900), // Orange/Amber #FF9900
          padding: const EdgeInsets.symmetric(vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          elevation: 0,
        ),
        child: Text(
          'Book Now — ${event.availableSeats} Seats Left',
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15),
        ),
      );
    } else {
      // General Free Peer: Show clean "Book Now" without seat remaining countdown
      return ElevatedButton(
        onPressed: () => _handleRegistrationTap(event),
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFFFF9900), // Orange/Amber #FF9900
          padding: const EdgeInsets.symmetric(vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          elevation: 0,
        ),
        child: const Text(
          'Book Now',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15),
        ),
      );
    }
  }

  Widget _buildPulseDot() {
    return Container(
      width: 8,
      height: 8,
      decoration: const BoxDecoration(
        color: Color(0xFFEF4444),
        shape: BoxShape.circle,
      ),
    );
  }

  Widget _buildLoadingSkeleton() {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: 3,
      itemBuilder: (context, index) {
        return Container(
          margin: const EdgeInsets.only(bottom: 24),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: const Color(0xFFF1F5F9), width: 1),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                height: 180,
                decoration: const BoxDecoration(
                  color: Color(0xFFF8FAFF),
                  borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 80,
                      height: 16,
                      decoration: BoxDecoration(
                        color: const Color(0xFFEEF2FF),
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      height: 24,
                      decoration: BoxDecoration(
                        color: const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      width: 200,
                      height: 16,
                      decoration: BoxDecoration(
                        color: const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Container(
                      width: double.infinity,
                      height: 48,
                      decoration: BoxDecoration(
                        color: const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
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
                context.read<EventBloc>().add(const FetchEventsEvent(forceRefresh: true));
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF4F46E5),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: const Text('Try Again', style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }

  void _handleRegistrationTap(EventModel event) {
    // Check if can register reason is specified
    if (!event.canRegister && event.canRegisterReason != null) {
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text('Registration Restricted'),
          content: Text(event.canRegisterReason!),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('OK', style: TextStyle(color: Color(0xFF4F46E5))),
            ),
          ],
        ),
      );
      return;
    }

    // Check membership states to see if we should trigger the visitor flow (for Unity Peers who are not Circle Peers)
    final profileState = context.read<ProfileBloc>().state;
    bool isCirclePeer = false;
    if (profileState is ProfileSuccess) {
      final joinedCircles = profileState.profile.joinedCircles;
      if (event.circle != null) {
        isCirclePeer = joinedCircles.any(
          (c) => c.id.toString() == event.circle!.id.toString(),
        );
      }
    }

    // Direct registration API call
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text('Confirm Registration'),
          content: Text(
            event.isPaid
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
                // Trigger event registration event in BLoC (with eventId for visitor registration if they are a Unity Peer)
                context.read<EventBloc>().add(RegisterForEventEvent(
                  occurrenceId: event.occurrenceId,
                  eventId: !isCirclePeer ? event.eventId : null,
                ));
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF4F46E5),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: const Text('Confirm', style: TextStyle(color: Colors.white)),
            ),
          ],
        );
      },
    );
  }
}
