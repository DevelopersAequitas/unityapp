import 'dart:async';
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
import 'package:unity/features/profile/domain/entities/profile_entity.dart';
import 'package:unity/services/auth_storage.dart';
import 'package:unity/services/access_control_service.dart';
import 'package:unity/features/subscription/presentation/screens/subscription_screen.dart';
import 'package:unity/shared_widgets/error_state_view.dart';

// Split widgets
import 'package:unity/features/peers/presentation/widgets/events/event_loading_skeleton.dart';
import 'package:unity/features/peers/presentation/widgets/events/event_category_row.dart';
import 'package:unity/features/peers/presentation/widgets/events/event_card.dart';
import 'package:unity/features/peers/presentation/widgets/events/event_date_selector.dart';
import 'package:unity/features/peers/presentation/widgets/events/event_filter_bar.dart';
import 'package:unity/features/peers/presentation/widgets/events/event_timeline_tile.dart';
import 'package:unity/features/peers/presentation/widgets/events/event_timeline_skeleton.dart';
import 'package:unity/features/peers/presentation/screens/event_pass_screen.dart';
import 'package:unity/features/peers/presentation/screens/event_details_screen.dart';
import 'package:unity/features/peers/presentation/widgets/events/cross_circle_reason_dialog.dart';
import 'package:unity/services/event_service.dart';
import 'package:unity/widgets/custom_textfield.dart';
import 'package:unity/widgets/phone_input_text_field.dart';

class EventsScreen extends StatefulWidget {
  final String? filterCircleId;
  final String? filterCircleName;

  const EventsScreen({super.key, this.filterCircleId, this.filterCircleName});

  @override
  State<EventsScreen> createState() => _EventsScreenState();
}

class _EventsScreenState extends State<EventsScreen>
    with WidgetsBindingObserver {
  final TextEditingController _searchController = TextEditingController();
  bool _isSearching = false;
  String _selectedCategory = 'All';

  // Drop-down filters
  String _selectedFormat = 'All';
  String _selectedOpenTo = 'All';
  String _selectedDateRange = 'All';
  DateTime? _customSelectedDate;
  String _selectedTopic = 'All';

  final Set<String> _bookmarkedIds = {};

  String? _activeFilterCircleId;
  String? _activeFilterCircleName;
  Timer? _autoRefreshTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _activeFilterCircleId = widget.filterCircleId;
    _activeFilterCircleName = widget.filterCircleName;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<EventBloc>().add(
          const FetchEventsEvent(forceRefresh: true),
        );
      }
    });
    _startAutoRefreshTimer();
  }

  void _startAutoRefreshTimer() {
    _autoRefreshTimer?.cancel();
    // Periodically fetch events silently every 5 seconds for real-time status updates without flickering
    _autoRefreshTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (mounted) {
        context.read<EventBloc>().add(
          const FetchEventsEvent(forceRefresh: false),
        );
      }
    });
  }

  @override
  void dispose() {
    _autoRefreshTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    _searchController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      debugPrint(
        '[EventsScreen] App resumed from background/browser -> Auto-refreshing events silently in background',
      );
      context.read<EventBloc>().add(
        const FetchEventsEvent(forceRefresh: false),
      );
    }
  }

  Future<void> _openUrl(String urlString) async {
    debugPrint('[EventsScreen] Launching URL: $urlString');
    final Uri url = Uri.parse(urlString);
    try {
      if (await canLaunchUrl(url)) {
        await launchUrl(url, mode: LaunchMode.externalApplication);
        // Fast real-time polling every 3s after opening payment URL
        int pollCount = 0;
        Timer.periodic(const Duration(seconds: 3), (timer) {
          pollCount++;
          if (!mounted || pollCount > 10) {
            timer.cancel();
            return;
          }
          debugPrint('[EventsScreen] Post-payment poll #$pollCount');
          context.read<EventBloc>().add(
            const FetchEventsEvent(forceRefresh: false),
          );
        });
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
    final todayStart = DateTime(now.year, now.month, now.day);

    // 1. Filter out past/ended occurrences (unless Completed category is selected)
    DateTime activeFilterStart = todayStart;
    if (_selectedDateRange == 'This Weekend') {
      final int weekday = now.weekday;
      activeFilterStart = todayStart.add(Duration(days: 6 - weekday));
    } else if (_selectedDateRange == 'This Month') {
      activeFilterStart = DateTime(now.year, now.month, 1);
    }

    final activeEvents = allEvents.where((event) {
      final isEnded = now.isAfter(event.endAt.toLocal());
      if (_selectedCategory == 'Completed') {
        return isEnded;
      }
      return !isEnded && !event.endAt.toLocal().isBefore(activeFilterStart);
    }).toList();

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
        final isJoined = event.userRegistration != null;
        if (!isBookmarked && !isJoined) return false;
      } else if (_selectedCategory != 'All' &&
          _selectedCategory != 'Completed') {
        // Retrieve user profile location info
        final profileState = context.read<ProfileBloc>().state;
        String? userCity;
        String? userState;
        String? userCountry;
        if (profileState is ProfileSuccess) {
          userCity = profileState.profile.city;
          userState = profileState.profile.state;
          userCountry = profileState.profile.country;
        }

        String scope = 'Circle';
        if (event.eventCategory != null && event.eventCategory!.isNotEmpty) {
          final cat = event.eventCategory!.trim().toLowerCase();
          if (cat == 'circle') {
            scope = 'Circle';
          } else if (cat == 'city') {
            scope = 'City';
          } else if (cat == 'state') {
            scope = 'State';
          } else if (cat == 'national') {
            scope = 'National';
          } else {
            scope = cat[0].toUpperCase() + cat.substring(1);
          }
        } else {
          // Infer scope from location details if category is null
          if (event.location?.state != null &&
              event.location!.state!.isNotEmpty) {
            final st = event.location!.state!.toLowerCase();
            if (st.contains('national') ||
                st.contains('india') ||
                st.contains('country')) {
              scope = 'National';
            } else {
              scope = 'State';
            }
          } else if (event.location?.city != null &&
              event.location!.city!.isNotEmpty) {
            scope = 'City';
          } else if (event.circle != null ||
              event.eventType == 'circle_meeting') {
            scope = 'Circle';
          } else {
            scope = 'National';
          }
        }

        final selCat = _selectedCategory.toLowerCase();

        final List<String> eventLocationParts = [];
        if (event.locationText != null) {
          eventLocationParts.add(event.locationText!);
        }
        if (event.location?.city != null) {
          eventLocationParts.add(event.location!.city!);
        }
        if (event.location?.state != null) {
          eventLocationParts.add(event.location!.state!);
        }
        if (event.location?.venueName != null) {
          eventLocationParts.add(event.location!.venueName!);
        }
        if (event.location?.addressLine != null) {
          eventLocationParts.add(event.location!.addressLine!);
        }
        if (event.location?.text != null) {
          eventLocationParts.add(event.location!.text!);
        }

        final combinedEventLocation = eventLocationParts
            .join(' ')
            .trim()
            .toLowerCase();

        if (selCat == 'circle') {
          if (scope.toLowerCase() != 'circle') return false;
        } else if (selCat == 'city') {
          bool matchesCity = false;
          if (userCity != null && userCity.trim().isNotEmpty) {
            final uc = userCity.trim().toLowerCase();
            if (combinedEventLocation.contains(uc)) {
              matchesCity = true;
            }
          }
          if (userCity != null && userCity.trim().isNotEmpty) {
            if (!matchesCity) return false;
          } else {
            if (scope.toLowerCase() != 'city' &&
                (event.location?.city == null ||
                    event.location!.city!.isEmpty)) {
              return false;
            }
          }
        } else if (selCat == 'state') {
          bool matchesState = false;
          if (userState != null && userState.trim().isNotEmpty) {
            final us = userState.trim().toLowerCase();
            if (combinedEventLocation.contains(us)) {
              matchesState = true;
            }
          }
          if (userState != null && userState.trim().isNotEmpty) {
            if (!matchesState) return false;
          } else {
            if (scope.toLowerCase() != 'state' &&
                (event.location?.state == null ||
                    event.location!.state!.isEmpty)) {
              return false;
            }
          }
        } else if (selCat == 'national') {
          bool matchesNational = false;
          if (userCountry != null && userCountry.trim().isNotEmpty) {
            final uco = userCountry.trim().toLowerCase();
            if (combinedEventLocation.contains(uco) ||
                combinedEventLocation.contains('india') ||
                combinedEventLocation.contains('national')) {
              matchesNational = true;
            }
          } else {
            matchesNational =
                combinedEventLocation.contains('india') ||
                combinedEventLocation.contains('national') ||
                scope.toLowerCase() == 'national';
          }
          if (!matchesNational) return false;
        } else {
          if (scope.toLowerCase() != selCat) return false;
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

      if (_customSelectedDate != null) {
        final target = _customSelectedDate!;
        final targetStart = DateTime(target.year, target.month, target.day);
        final targetEnd = DateTime(target.year, target.month, target.day, 23, 59, 59, 999);
        if (event.startAt.isAfter(targetEnd) || event.endAt.isBefore(targetStart)) {
          return false;
        }
      } else if (_selectedDateRange != 'All') {
        final todayStart = DateTime(now.year, now.month, now.day);
        final todayEnd = DateTime(
          now.year,
          now.month,
          now.day,
          23,
          59,
          59,
          999,
        );

        switch (_selectedDateRange) {
          case 'Today':
            if (event.startAt.isAfter(todayEnd) ||
                event.endAt.isBefore(todayStart)) {
              return false;
            }
            break;
          case 'This Weekend':
            final int weekday = now.weekday;
            final DateTime saturdayStart = todayStart.add(
              Duration(days: 6 - weekday),
            );
            final DateTime sundayEnd = todayStart
                .add(Duration(days: 8 - weekday))
                .subtract(const Duration(milliseconds: 1));
            if (event.startAt.isAfter(sundayEnd) ||
                event.endAt.isBefore(saturdayStart)) {
              return false;
            }
            break;
          case 'This Month':
            final startOfMonth = DateTime(now.year, now.month, 1);
            final endOfMonth = DateTime(
              now.year,
              now.month + 1,
              1,
            ).subtract(const Duration(milliseconds: 1));
            if (event.startAt.isAfter(endOfMonth) ||
                event.endAt.isBefore(startOfMonth)) {
              return false;
            }
            break;
          case 'Completed':
            // Already handled at activeEvents level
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
            if (AccessControlService.isFreePeer) {
              Navigator.push(context, SubscriptionScreen.route());
            } else {
              AppSnackBar.showSuccess(
                context,
                state.registrationSuccessMessage!,
              );
            }
          } else if (state.registrationErrorMessage != null) {
            AppSnackBar.showError(context, state.registrationErrorMessage!);
          }
          if (state.registrationData != null &&
              (state.registrationData!['payment_required'] == true ||
                  state.registrationData!['requires_payment'] == true)) {
            _showPaymentBottomSheet(context, state.registrationData!);
          } else if (state.checkoutUrl != null &&
              state.checkoutUrl!.isNotEmpty) {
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
                  EventDateSelector(
                    selectedDateRange: _selectedDateRange,
                    customSelectedDate: _customSelectedDate,
                    onDateRangeSelected: (range) {
                      setState(() {
                        _selectedDateRange = range;
                      });
                    },
                    onCustomDateSelected: (date) {
                      setState(() {
                        _customSelectedDate = date;
                      });
                    },
                  ),
                  EventFilterBar(
                    selectedCategory: _selectedCategory,
                    onCategorySelected: (cat) => setState(() => _selectedCategory = cat),
                  ),
                ],
                const SizedBox(height: 8),
                Expanded(
                  child: BlocBuilder<ProfileBloc, ProfileState>(
                    builder: (context, profileState) {
                      return BlocBuilder<EventBloc, EventBlocState>(
                        builder: (context, state) {
                          if (state is EventLoading) {
                            return const EventTimelineSkeleton();
                          } else if (state is EventLoaded) {
                            final filtered = _getFilteredEvents(state.events);
                            return _buildEventsList(filtered, state);
                          } else if (state is EventError) {
                            return _buildErrorState(state.message);
                          }
                          return const EventTimelineSkeleton();
                        },
                      );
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
                border: Border.all(color: const Color(0xFFF1F5F9), width: 1.2),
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
          : Text(
              'Events',
              style: AppTypography.appBarTitle.withColor(AppColor.textPrimary),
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
        final hasImage =
            resolvedUrl.isNotEmpty &&
            !resolvedUrl.contains('peersuser.png') &&
            (resolvedUrl.startsWith('http') ||
                resolvedUrl.startsWith('assets/'));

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

  Widget _buildEventsList(List<EventModel> events, EventLoaded eventState) {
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
        final isLast = index == events.length - 1;
        final isCirclePeer =
            event.circle != null &&
            joinedCircles.any(
              (c) => c.id.toString() == event.circle!.id.toString(),
            );

        return EventTimelineTile(
          event: event,
          isLast: isLast,
          isBookmarked: _bookmarkedIds.contains(event.occurrenceId),
          isRegisteringThisEvent: eventState.isOccurrenceRegistering(
            event.occurrenceId,
          ),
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
            AppSnackBar.showInfo(
              context,
              "Response updated: You won't be attending.",
            );
          },
          onOpenUrl: _openUrl,
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => EventDetailsScreen(
                  event: event,
                  isCirclePeer: isCirclePeer,
                  hasAnyCircle: hasAnyCircle,
                  onRegisterTap: () => _handleRegistrationTap(event, isCirclePeer),
                  onShowQRCodeTap: () => _showQRCodeDialog(event),
                  onCancelAttendanceTap: () {
                    AppSnackBar.showInfo(
                      context,
                      "Response updated: You won't be attending.",
                    );
                  },
                  onOpenUrl: _openUrl,
                ),
              ),
            ).then((_) {
              if (context.mounted) {
                context.read<EventBloc>().add(
                  const FetchEventsEvent(forceRefresh: true),
                );
              }
            });
          },
        );
      },
    );
  }

  void _showQRCodeDialog(EventModel event) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => EventPassScreen(event: event)),
    ).then((_) {
      if (mounted) {
        context.read<EventBloc>().add(
          const FetchEventsEvent(forceRefresh: true),
        );
      }
    });
  }

  Widget _buildErrorState(String message) {
    return ErrorStateView(
      onRetry: () {
        context.read<EventBloc>().add(
          const FetchEventsEvent(forceRefresh: true),
        );
      },
    );
  }

  void _handleRegistrationTap(EventModel event, bool isCirclePeer) async {
    final profileState = context.read<ProfileBloc>().state;
    bool hasAnyCircle = false;
    ProfileEntity? profile;
    if (profileState is ProfileSuccess) {
      profile = profileState.profile;
      hasAnyCircle = profile.joinedCircles.isNotEmpty;
    }

    // Condition: If user has not joined any circle, register user as a visitor directly!
    if (!hasAnyCircle) {
      _showVisitorRegistrationDialog(event, profile);
      return;
    }

    final isCrossCircle = hasAnyCircle && event.circle != null && !isCirclePeer;

    if (!isCrossCircle &&
        !event.canRegister &&
        event.canRegisterReason != null) {
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: const Text('Registration Restricted'),
          content: Text(event.canRegisterReason!),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text('OK', style: TextStyle(color: AppColor.primary)),
            ),
          ],
        ),
      );
      return;
    }

    final regStatus = event.userRegistration?.status?.toLowerCase() ?? '';

    if (isCrossCircle &&
        (regStatus == 'requested' ||
            regStatus == 'pending' ||
            regStatus == 'pending_approval')) {
      // Check if admin approved by calling register API again
      context.read<EventBloc>().add(
        RegisterForEventEvent(
          occurrenceId: event.occurrenceId,
          eventId: event.eventId,
          isCrossCircle: false,
        ),
      );
      return;
    }

    if (isCrossCircle && regStatus != 'approved' && regStatus != 'registered') {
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
        hideCoupon: true,
      );
      return;
    }

    if (isCrossCircle && regStatus == 'approved') {
      CrossCircleReasonDialog.show(
        context,
        eventTitle: event.title,
        onSubmit: (_) {
          context.read<EventBloc>().add(
            RegisterForEventEvent(
              occurrenceId: event.occurrenceId,
              eventId: event.eventId,
              isCrossCircle: false,
            ),
          );
        },
        onSubmitCoupon: (couponCode) {
          context.read<EventBloc>().add(
            RegisterForEventEvent(
              occurrenceId: event.occurrenceId,
              eventId: event.eventId,
              isCrossCircle: false,
              couponCode: couponCode,
            ),
          );
        },
        allowCouponOnly: true,
      );
      return;
    }

    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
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
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text(
                'Confirm',
                style: TextStyle(color: Colors.white),
              ),
            ),
          ],
        );
      },
    );
  }

  void _showVisitorRegistrationDialog(
    EventModel event,
    ProfileEntity? profile,
  ) async {
    ProfileEntity? userProfile = profile;
    if (userProfile == null || userProfile.phone?.trim().isEmpty == true) {
      final profileState = context.read<ProfileBloc>().state;
      if (profileState is ProfileSuccess) {
        userProfile = profileState.profile;
      }
    }

    final String initialName = userProfile?.fullName.isNotEmpty == true
        ? userProfile!.fullName
        : '${userProfile?.firstName ?? ''} ${userProfile?.lastName ?? ''}'
              .trim();
    String initialEmail = userProfile?.email ?? '';
    if (initialEmail.isEmpty) {
      initialEmail = (await AuthStorage().getUserEmail()) ?? '';
    }
    String initialPhone = userProfile?.phone ?? '';
    if (initialPhone.isEmpty) {
      initialPhone = (await AuthStorage().getUserPhone()) ?? '';
    }
    final String initialCompany = userProfile?.companyName ?? '';
    final String initialCity = userProfile?.city ?? userProfile?.location ?? '';

    final nameController = TextEditingController(text: initialName);
    final emailController = TextEditingController(text: initialEmail);
    final phoneController = TextEditingController(text: initialPhone);
    final companyController = TextEditingController(text: initialCompany);
    final cityController = TextEditingController(text: initialCity);
    final couponController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    if (!mounted) return;

    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          titlePadding: const EdgeInsets.fromLTRB(24, 24, 24, 8),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 24,
            vertical: 8,
          ),
          actionsPadding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColor.buttonbackgroundcolor.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Iconsax.user_add,
                  color: AppColor.buttonbackgroundcolor,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Register as Visitor',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                    color: AppColor.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Confirm details to register for "${event.title}".',
                    style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
                  ),
                  const SizedBox(height: 16),
                  CustomTextField(
                    controller: nameController,
                    label: 'Full Name *',
                    hint: 'Enter your name',
                    validator: (v) => v == null || v.trim().isEmpty
                        ? 'Name is required'
                        : null,
                  ),
                  const SizedBox(height: 14),
                  CustomTextField(
                    controller: emailController,
                    label: 'Email Address *',
                    hint: 'Enter your email',
                    keyboardType: TextInputType.emailAddress,
                    validator: (v) => v == null || v.trim().isEmpty
                        ? 'Email is required'
                        : null,
                  ),
                  const SizedBox(height: 14),
                  PhoneInputTextField(
                    controller: phoneController,
                    label: 'Phone Number *',
                    hint: 'Enter phone number',
                  ),
                  const SizedBox(height: 14),
                  CustomTextField(
                    controller: companyController,
                    label: 'Company Name',
                    hint: 'Enter company name (optional)',
                  ),
                  const SizedBox(height: 14),
                  CustomTextField(
                    controller: cityController,
                    label: 'City *',
                    hint: 'Enter city',
                    validator: (v) => v == null || v.trim().isEmpty
                        ? 'City is required'
                        : null,
                  ),
                  const SizedBox(height: 14),
                  CustomTextField(
                    controller: couponController,
                    label: 'Pass / Coupon Code (Optional)',
                    hint: 'e.g., VIPPASS2026',
                    prefixIcon: const Icon(Iconsax.ticket, size: 18),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(
                'Cancel',
                style: TextStyle(
                  color: Colors.grey.shade600,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            ElevatedButton(
              onPressed: () {
                if (formKey.currentState!.validate()) {
                  final String fullPhone = phoneController.text.trim();
                  final String coupon = couponController.text.trim();
                  final visitorData = {
                    'visitor_name': nameController.text.trim(),
                    'visitor_email': emailController.text.trim(),
                    'visitor_phone': fullPhone,
                    'visitor_company': companyController.text.trim(),
                    'visitor_city': cityController.text.trim(),
                    if (coupon.isNotEmpty) 'coupon_code': coupon,
                  };
                  Navigator.pop(dialogContext);
                  context.read<EventBloc>().add(
                    RegisterForEventEvent(
                      occurrenceId: event.occurrenceId,
                      eventId: event.eventId,
                      isVisitor: true,
                      couponCode: coupon.isNotEmpty ? coupon : null,
                      visitorData: visitorData,
                    ),
                  );
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColor.buttonbackgroundcolor,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 12,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text(
                'Register Now',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
              ),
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
          Icon(Iconsax.activity, color: AppColor.primary, size: 20),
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
            icon: Icon(
              Icons.close_rounded,
              color: AppColor.textSecondary,
              size: 20,
            ),
          ),
        ],
      ),
    );
  }

  void _showPaymentBottomSheet(
    BuildContext context,
    Map<String, dynamic> regData,
  ) {
    final registrationId = regData['registration_id']?.toString() ?? '';
    final checkoutUrl =
        regData['checkout_url']?.toString() ??
        regData['payment_url']?.toString() ??
        '';
    final amount = regData['amount']?.toString() ?? '0.00';
    final currency = regData['currency']?.toString() ?? 'INR';
    final message =
        regData['message']?.toString() ??
        'Payment is required to complete your registration.';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        bool verifying = false;

        return StatefulBuilder(
          builder: (dialogContext, setModalState) {
            return Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
              ),
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade300,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Icon(
                    Icons.payment_rounded,
                    color: Color(0xFF6366F1),
                    size: 48,
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Event Registration Payment',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1E293B),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    message,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 14,
                      color: Color(0xFF64748B),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Type',
                              style: TextStyle(
                                color: Color(0xFF64748B),
                                fontSize: 14,
                              ),
                            ),
                            const Text(
                              'Cross Circle Member',
                              style: TextStyle(
                                color: Color(0xFF1E293B),
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Amount Due',
                              style: TextStyle(
                                color: Color(0xFF64748B),
                                fontSize: 14,
                              ),
                            ),
                            Text(
                              '$currency $amount',
                              style: const TextStyle(
                                color: Color(0xFF6366F1),
                                fontWeight: FontWeight.bold,
                                fontSize: 18,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton.icon(
                    onPressed: checkoutUrl.isNotEmpty
                        ? () => _openUrl(checkoutUrl)
                        : null,
                    icon: const Icon(Icons.open_in_new, color: Colors.white),
                    label: const Text(
                      'Pay Now',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF6366F1),
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      elevation: 0,
                    ),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: verifying || registrationId.isEmpty
                        ? null
                        : () async {
                            setModalState(() => verifying = true);
                            try {
                              final response = await EventService()
                                  .checkPaymentStatus(registrationId);
                              if (response['success'] == true) {
                                final data = response['data'] ?? {};
                                final isRegistered =
                                    data['is_registered'] == true ||
                                    data['status'] == 'completed' ||
                                    data['payment_status'] == 'completed';

                                if (isRegistered) {
                                  if (context.mounted) {
                                    AppSnackBar.showSuccess(
                                      context,
                                      'Payment completed successfully! Registration confirmed.',
                                    );
                                    context.read<EventBloc>().add(
                                      const FetchEventsEvent(
                                        forceRefresh: true,
                                      ),
                                    );
                                    Navigator.pop(sheetContext);
                                  }
                                  return;
                                }
                              }
                              if (context.mounted) {
                                AppSnackBar.showInfo(
                                  context,
                                  'Payment status is pending. Please complete the payment.',
                                );
                              }
                            } catch (e) {
                              if (context.mounted) {
                                AppSnackBar.showError(
                                  context,
                                  'Error verifying payment status: $e',
                                );
                              }
                            } finally {
                              setModalState(() => verifying = false);
                            }
                          },
                    icon: verifying
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Color(0xFF6366F1),
                            ),
                          )
                        : const Icon(
                            Icons.check_circle_outline,
                            color: Color(0xFF6366F1),
                          ),
                    label: Text(
                      verifying ? 'Verifying...' : 'Verify Payment',
                      style: const TextStyle(
                        color: Color(0xFF6366F1),
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      side: const BorderSide(
                        color: Color(0xFF6366F1),
                        width: 1.5,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            );
          },
        );
      },
    );
  }
}
