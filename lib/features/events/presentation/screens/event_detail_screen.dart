import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity_app/features/events/domain/entities/event_registration_entity.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/services/deep_link_service.dart';
import '../../../../core/services/razorpay_service.dart';
import '../../../../core/widgets/app_common_bar.dart';
import '../../../../core/widgets/app_gradient_background.dart';
import '../../../../core/widgets/app_snack_bar.dart';
import '../../../../core/widgets/gst_prompt_sheet.dart';
import '../../../circles/domain/entities/circle_open_category_entity.dart';
import '../../../circles/domain/entities/flat_open_category_item.dart';
import '../../../circles/domain/usecases/get_circle_open_categories_usecase.dart';
import '../../../circles/presentation/bloc/circles_bloc.dart';
import '../../../circles/presentation/bloc/circles_event.dart';
import '../../../profile/presentation/bloc/profile_bloc.dart';
import '../../../profile/presentation/bloc/profile_event.dart';
import '../../domain/entities/event_entity.dart';
import '../../domain/repositories/events_repository.dart';
import '../../../speed_networking/presentation/utils/speed_networking_event_mapper.dart';
import '../bloc/event_detail_bloc.dart';
import '../bloc/event_detail_event.dart';
import '../bloc/event_detail_state.dart';
import '../utils/event_share_helper.dart';
import '../widgets/event_category_picker_sheet.dart';
import '../widgets/event_detail_bottom_bar.dart';
import '../widgets/event_detail_header_image.dart';
import '../widgets/event_detail_info_section.dart';
import '../widgets/event_detail_organized_by.dart';
import '../widgets/event_feedback_bottom_sheet.dart';
import '../widgets/event_feedback_section.dart';
import '../widgets/event_request_bottom_sheet.dart';

class EventDetailScreen extends StatefulWidget {
  final EventEntity event;
  final bool initialOpenFeedback;

  const EventDetailScreen({
    super.key,
    required this.event,
    this.initialOpenFeedback = false,
  });

  @override
  State<EventDetailScreen> createState() => _EventDetailScreenState();
}

class _EventDetailScreenState extends State<EventDetailScreen> {
  FlatOpenCategoryItem? _selectedCategory;
  List<FlatOpenCategoryItem> _circleCategories = [];
  String? _openedPaymentOrderId;
  bool _gstPromptHandledForCurrentCheckout = false;
  bool _feedbackSubmitted = false;
  int? _submittedFeedbackRating;

  @override
  void initState() {
    super.initState();
    if (widget.event.isSpeedNetworking ||
        widget.event.actionButton?.isSpeedNetworking == true) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        Navigator.of(context).pushReplacementNamed(
          AppRoutes.speedNetworkingLobby,
          arguments: {
            'eventId': widget.event.eventId,
            'initialEvent': speedNetworkingEventFromEventEntity(widget.event),
          },
        );
      });
      return;
    }

    context.read<EventDetailBloc>().add(
      LoadEventDetailEvent(
        eventId: widget.event.eventId,
        occurrenceId: widget.event.occurrenceId,
      ),
    );

    final profileState = context.read<ProfileBloc>().state;
    if (profileState.profile == null) {
      context.read<ProfileBloc>().add(const ProfileFetchRequested());
    }
    final circlesState = context.read<CirclesBloc>().state;
    if (circlesState.myCircles.isEmpty) {
      context.read<CirclesBloc>().add(const CirclesFetchRequested());
    }

    _loadUserFeedback(initialAutoOpen: widget.initialOpenFeedback);
  }

  Future<void> _loadUserFeedback({bool initialAutoOpen = false}) async {
    try {
      final repo = context.read<EventsRepository>();
      final data = await repo.getEventFeedback(eventId: widget.event.eventId);
      if (!mounted) return;

      if (data != null) {
        final bool hasSubmitted =
            data['has_submitted'] == true ||
            data['is_submitted'] == true ||
            data['has_feedback'] == true ||
            data['feedback'] != null ||
            data['rating'] != null;

        if (hasSubmitted) {
          final fb = data['feedback'] is Map<String, dynamic>
              ? data['feedback'] as Map<String, dynamic>
              : data;
          final rating =
              int.tryParse(fb['rating']?.toString() ?? '') ??
              (fb['rating'] is num ? (fb['rating'] as num).toInt() : null);

          setState(() {
            _feedbackSubmitted = true;
            if (rating != null && rating > 0) {
              _submittedFeedbackRating = rating;
            }
          });
        }
      }
    } catch (e) {
      debugPrint('[EVENT FEEDBACK] _loadUserFeedback error: $e');
    } finally {
      if (mounted && initialAutoOpen && !_feedbackSubmitted) {
        final currentEvent =
            context.read<EventDetailBloc>().state.event ?? widget.event;
        if (_isEventCompleted(currentEvent)) {
          _showFeedbackModal();
        }
      }
    }
  }

  bool _isEventCompleted(EventEntity event) => event.isEnded;

  void _showFeedbackModal() {
    if (_feedbackSubmitted) return;
    final currentEvent =
        context.read<EventDetailBloc>().state.event ?? widget.event;
    if (!_isEventCompleted(currentEvent)) return;

    EventFeedbackBottomSheet.show(
      context,
      event: currentEvent,
      onSubmitted: (rating, feedback) {
        if (!mounted) return;
        setState(() {
          _feedbackSubmitted = true;
          _submittedFeedbackRating = rating;
        });
      },
    );
  }

  @override
  void dispose() {
    RazorpayService.instance.clear();
    super.dispose();
  }

  Future<void> _loadCircleCategories([String? circleIdOverride]) async {
    final cId =
        circleIdOverride ??
        widget.event.circleId ??
        (widget.event.circleIds.isNotEmpty
            ? widget.event.circleIds.first
            : null) ??
        widget.event.circle?.id;
    if (cId == null || cId.isEmpty) return;
    try {
      final useCase = context.read<GetCircleOpenCategoriesUseCase>();
      final open = await useCase(
        cId,
      ).catchError((_) => <CircleOpenCategoryEntity>[]);
      final flat = <FlatOpenCategoryItem>[];

      void extractLeafs(
        List<CircleOpenCategoryEntity> nodes, {
        String? sector,
        String? subcategory,
      }) {
        for (final node in nodes) {
          if (node.children.isEmpty) {
            if (!node.isClosed) {
              flat.add(
                FlatOpenCategoryItem(
                  id: node.id,
                  name: node.name,
                  sectorName: sector ?? node.name,
                  subcategoryName: subcategory,
                ),
              );
            }
          } else {
            extractLeafs(
              node.children,
              sector: sector ?? node.name,
              subcategory: sector != null ? (subcategory ?? node.name) : null,
            );
          }
        }
      }

      extractLeafs(open);
      if (mounted) setState(() => _circleCategories = flat);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final profile = context.watch<ProfileBloc>().state.profile;
    final myCircles = context.watch<CirclesBloc>().state.myCircles;
    final isPro = profile?.isPro ?? false;
    final userCircleMemberships = profile?.circleMemberships ?? [];

    return BlocConsumer<EventDetailBloc, EventDetailState>(
      listener: (context, state) {
        if (state.event != null &&
            (state.event!.isSpeedNetworking ||
                state.event!.actionButton?.isSpeedNetworking == true)) {
          Navigator.of(context).pushReplacementNamed(
            AppRoutes.speedNetworkingLobby,
            arguments: {
              'eventId': state.event!.eventId,
              'initialEvent': speedNetworkingEventFromEventEntity(state.event!),
            },
          );
          return;
        }
        if (state.errorMessage != null) {
          AppSnackBar.showError(context, state.errorMessage!);
        }
        if (state.successMessage != null) {
          AppSnackBar.showSuccess(context, state.successMessage!);
        }
        if (state.status == EventDetailStatus.paymentRequired &&
            state.registration != null) {
          _handlePayment(state, widget.event);
        }
        if (state.event != null && _circleCategories.isEmpty) {
          final event = state.event!;
          final eventCircleIds = <String>{
            if (event.circle?.id != null && event.circle!.id.isNotEmpty)
              event.circle!.id.trim(),
            if (event.circleId != null && event.circleId!.isNotEmpty)
              event.circleId!.trim(),
            ...event.circleIds
                .map((id) => id.trim())
                .where((id) => id.isNotEmpty),
            ...event.circles
                .map((c) => c.id.trim())
                .where((id) => id.isNotEmpty),
          };
          final userCircleIds = <String>{
            if (profile?.activeCircleId != null &&
                profile!.activeCircleId!.isNotEmpty)
              profile.activeCircleId!.trim(),
            if (profile?.activeCircle?.id != null &&
                profile!.activeCircle!.id.isNotEmpty)
              profile.activeCircle!.id.trim(),
            ...userCircleMemberships
                .map((m) => m.circleId.trim())
                .where((id) => id.isNotEmpty),
            ...profile?.categories
                    .map((c) => c.circleId.trim())
                    .where((id) => id.isNotEmpty) ??
                [],
            ...myCircles.map((c) => c.id.trim()).where((id) => id.isNotEmpty),
          };
          final userCircleNames = <String>{
            if (profile?.activeCircle?.name != null)
              profile!.activeCircle!.name.toLowerCase().trim(),
            ...userCircleMemberships
                .map((m) => m.circleName.toLowerCase().trim())
                .where((n) => n.isNotEmpty),
            ...userCircleMemberships
                .map((m) => (m.circleSlug ?? '').toLowerCase().trim())
                .where((s) => s.isNotEmpty),
            ...myCircles
                .map((c) => c.name.toLowerCase().trim())
                .where((n) => n.isNotEmpty),
            ...myCircles
                .map((c) => (c.slug ?? '').toLowerCase().trim())
                .where((s) => s.isNotEmpty),
          };
          final eventCircleName = (event.circle?.name ?? '')
              .toLowerCase()
              .trim();
          final eventCircleSlug = (event.circle?.slug ?? '')
              .toLowerCase()
              .trim();

          final isSame =
              eventCircleIds.any((id) => userCircleIds.contains(id)) ||
              (eventCircleName.isNotEmpty &&
                  userCircleNames.contains(eventCircleName)) ||
              (eventCircleSlug.isNotEmpty &&
                  userCircleNames.contains(eventCircleSlug));

          if (!isSame && eventCircleIds.isNotEmpty) {
            _loadCircleCategories(eventCircleIds.first);
          }
        }
      },
      builder: (context, state) {
        // Merge image URL and details to avoid losing image from list state
        final currentEvent = state.event != null
            ? ((state.event!.imageUrl == null ||
                          state.event!.imageUrl!.isEmpty) &&
                      widget.event.imageUrl != null
                  ? state.event!.copyWith(imageUrl: widget.event.imageUrl)
                  : state.event!)
            : widget.event;

        final userJoinedCircleIds = <String>{
          if (profile?.activeCircleId != null &&
              profile!.activeCircleId!.isNotEmpty)
            profile.activeCircleId!.trim(),
          if (profile?.activeCircle?.id != null &&
              profile!.activeCircle!.id.isNotEmpty)
            profile.activeCircle!.id.trim(),
          ...userCircleMemberships
              .map((m) => m.circleId.trim())
              .where((id) => id.isNotEmpty),
          ...profile?.categories
                  .map((c) => c.circleId.trim())
                  .where((id) => id.isNotEmpty) ??
              [],
          ...myCircles.map((c) => c.id.trim()).where((id) => id.isNotEmpty),
        };

        final eventCircleIds = <String>{
          if (currentEvent.circle?.id != null &&
              currentEvent.circle!.id.isNotEmpty)
            currentEvent.circle!.id.trim(),
          if (currentEvent.circleId != null &&
              currentEvent.circleId!.isNotEmpty)
            currentEvent.circleId!.trim(),
          ...currentEvent.circleIds
              .map((id) => id.trim())
              .where((id) => id.isNotEmpty),
          ...currentEvent.circles
              .map((c) => c.id.trim())
              .where((id) => id.isNotEmpty),
        };

        final userJoinedCircleNames = <String>{
          if (profile?.activeCircle?.name != null)
            profile!.activeCircle!.name.toLowerCase().trim(),
          ...userCircleMemberships
              .map((m) => m.circleName.toLowerCase().trim())
              .where((n) => n.isNotEmpty),
          ...userCircleMemberships
              .map((m) => (m.circleSlug ?? '').toLowerCase().trim())
              .where((s) => s.isNotEmpty),
          ...myCircles
              .map((c) => c.name.toLowerCase().trim())
              .where((n) => n.isNotEmpty),
          ...myCircles
              .map((c) => (c.slug ?? '').toLowerCase().trim())
              .where((s) => s.isNotEmpty),
        };

        final eventCircleName = (currentEvent.circle?.name ?? '')
            .toLowerCase()
            .trim();
        final eventCircleSlug = (currentEvent.circle?.slug ?? '')
            .toLowerCase()
            .trim();

        final isSameCircleByName =
            (eventCircleName.isNotEmpty &&
                userJoinedCircleNames.contains(eventCircleName)) ||
            (eventCircleSlug.isNotEmpty &&
                userJoinedCircleNames.contains(eventCircleSlug));

        final isGlobalEvent =
            currentEvent.eventType.toLowerCase().contains('global') ||
            currentEvent.eventCategory.toLowerCase().contains('global');

        final isInEventCircle =
            isGlobalEvent ||
            eventCircleIds.any((id) => userJoinedCircleIds.contains(id)) ||
            isSameCircleByName;

        final userReg = currentEvent.userRegistration;
        final isPaidEvent = currentEvent.isPaidEvent;
        final isPaidFlag =
            userReg?.paymentStatus?.toLowerCase() == 'paid' ||
            userReg?.paymentStatus?.toLowerCase() == 'success';

        final hasValidUserReg =
            userReg != null &&
            userReg.registrationId != null &&
            userReg.registrationId!.trim().isNotEmpty &&
            (userReg.status != null && userReg.status!.trim().isNotEmpty ||
                userReg.isRegistered);

        final matchingRegistration =
            state.registration ??
            (hasValidUserReg
                ? EventRegistrationEntity(
                    registrationId: userReg.registrationId!,
                    eventId: currentEvent.eventId,
                    occurrenceId: currentEvent.occurrenceId,
                    status:
                        userReg.status ??
                        (userReg.isRegistered ? 'confirmed' : ''),
                    paymentStatus: userReg.paymentStatus,
                    paymentRequired:
                        userReg.paymentStatus == 'pending' ||
                        userReg.status == 'pending_payment' ||
                        (isPaidEvent && !isPaidFlag),
                    qrToken: userReg.qrToken,
                    qrCodeUrl: userReg.qrCodeUrl,
                    paymentUrl: userReg.checkoutUrl,
                    checkoutUrl: userReg.checkoutUrl,
                    attendeeName: userReg.attendeeName,
                    ticketPrice: currentEvent.ticketPrice,
                    location: currentEvent.location,
                    eventTitle: currentEvent.title,
                  )
                : null);

        final hasAnyJoinedCircle =
            userJoinedCircleIds.isNotEmpty || userJoinedCircleNames.isNotEmpty;

        return AppGradientBackground(
          child: Scaffold(
            backgroundColor: Colors.transparent,
            appBar: AppCommonBar(
              title: 'Event Details',
              showBack: true,
              showSearch: false,
              showChat: false,
              showNotifications: false,
              showProfile: false,
              actions: [
                IconButton(
                  icon: const Icon(Icons.share_outlined, size: 21),
                  tooltip: 'Share Event',
                  onPressed: () => EventShareHelper.shareEvent(currentEvent),
                ),
                const SizedBox(width: 4),
              ],
            ),
            bottomNavigationBar: EventDetailBottomBar(
              event: currentEvent,
              registration: matchingRegistration,
              isPro: isPro,
              isInEventCircle: isInEventCircle,
              hasAnyJoinedCircle: hasAnyJoinedCircle,
              isRegistering: state.isRegistering,
              onAttend: () => _handleAttend(currentEvent),
              onRequestToAttend: () => _showRequestModal(
                currentEvent,
                isInEventCircle: isInEventCircle,
                hasAnyJoinedCircle: hasAnyJoinedCircle,
              ),
              onUpgradeToPro: () =>
                  Navigator.pushNamed(context, AppRoutes.membershipPaywall),
              onProceedToPay: () => _handlePayment(state, currentEvent),
              onViewQr: () => _navigateToQr(
                state,
                currentEvent,
                isInEventCircle: isInEventCircle,
              ),
              onJoinSpeedNetworking: () =>
                  _navigateToSpeedNetworking(currentEvent),
              onGiveFeedback:
                  (_isEventCompleted(currentEvent) && !_feedbackSubmitted)
                  ? _showFeedbackModal
                  : null,
            ),
            body: SingleChildScrollView(
              padding: const EdgeInsets.only(bottom: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  EventDetailHeaderImage(
                    event: currentEvent,
                    onShareTap: () => EventShareHelper.shareEvent(currentEvent),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        EventDetailInfoSection(event: currentEvent),
                        const SizedBox(height: 16),
                        EventDetailOrganizedBy(event: currentEvent),
                        if (_isEventCompleted(currentEvent)) ...[
                          EventFeedbackSection(
                            event: currentEvent,
                            isSubmitted: _feedbackSubmitted,
                            submittedRating: _submittedFeedbackRating,
                            onGiveFeedback: _feedbackSubmitted
                                ? null
                                : _showFeedbackModal,
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  void _navigateToSpeedNetworking(EventEntity event) {
    AppRouter.toSpeedNetworkingEventDetails(
      context,
      eventId: event.eventId.isNotEmpty ? event.eventId : event.occurrenceId,
      initialEvent: speedNetworkingEventFromEventEntity(event),
    );
  }

  Future<void> _handleAttend(EventEntity event) async {
    if (event.isSpeedNetworking ||
        event.actionButton?.isSpeedNetworking == true ||
        event.actionButton?.label.toLowerCase().contains('speed networking') ==
            true ||
        event.actionButton?.label.toLowerCase().contains('speed networking') ==
            true) {
      _navigateToSpeedNetworking(event);
      return;
    }
    if (event.actionButton?.isAttending == true) {
      try {
        final repo = context.read<EventsRepository>();
        final ticket = await repo.attendEvent(event.eventId);
        if (!mounted) return;
        AppSnackBar.showSuccess(context, 'Attendance confirmed!');
        if (widget.event.isSpeedNetworking ||
            widget.event.actionButton?.isSpeedNetworking == true) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) return;
            Navigator.of(context).pushReplacementNamed(
              AppRoutes.speedNetworkingLobby,
              arguments: {
                'eventId': widget.event.eventId,
                'initialEvent': speedNetworkingEventFromEventEntity(
                  widget.event,
                ),
              },
            );
          });
          return;
        }

        context.read<EventDetailBloc>().add(
          LoadEventDetailEvent(
            eventId: event.eventId,
            occurrenceId: event.occurrenceId,
            isRefresh: true,
          ),
        );
        final ticketReg = EventRegistrationEntity(
          registrationId: ticket.ticketId,
          eventId: event.eventId,
          occurrenceId: event.occurrenceId,
          status: 'CONFIRMED',
          qrCodeUrl: ticket.qrImageUrl,
          qrToken: ticket.qrCodeData,
          eventTitle: event.title,
          location: event.location,
          startAt: event.startAt,
          endAt: event.endAt,
        );
        Navigator.pushNamed(
          context,
          AppRoutes.eventQrTicket,
          arguments: ticketReg,
        );
      } catch (e) {
        if (!mounted) return;
        AppSnackBar.showError(
          context,
          e.toString().replaceFirst('Exception: ', ''),
        );
      }
      return;
    }

    if (event.isPaidEvent) {
      final gstResult = await GstPromptSheet.ensureBeforePayment(context);
      if (!gstResult.proceed || !mounted) return;
      _gstPromptHandledForCurrentCheckout = true;
    }

    final occId =
        (event.occurrenceId.trim().isNotEmpty &&
            event.occurrenceId.trim() != event.eventId)
        ? event.occurrenceId.trim()
        : (context.read<EventDetailBloc>().state.event?.occurrenceId.trim() ??
              '');
    if (widget.event.isSpeedNetworking ||
        widget.event.actionButton?.isSpeedNetworking == true) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        Navigator.of(context).pushReplacementNamed(
          AppRoutes.speedNetworkingLobby,
          arguments: {
            'eventId': widget.event.eventId,
            'initialEvent': speedNetworkingEventFromEventEntity(widget.event),
          },
        );
      });
      return;
    }

    context.read<EventDetailBloc>().add(
      AttendEventEvent(eventId: event.eventId, occurrenceId: occId),
    );
  }

  void _showRequestModal(
    EventEntity event, {
    required bool isInEventCircle,
    required bool hasAnyJoinedCircle,
  }) {
    final cId =
        event.circleId ??
        (event.circleIds.isNotEmpty ? event.circleIds.first : null) ??
        event.circle?.id;
    final isVisitorWithoutCircle =
        (!isInEventCircle && !hasAnyJoinedCircle) ||
        (event.userContext?.isGuest == true && !isInEventCircle);

    if (!isInEventCircle &&
        _circleCategories.isEmpty &&
        cId != null &&
        cId.isNotEmpty) {
      _loadCircleCategories(cId);
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setModalState) {
          return EventRequestBottomSheet(
            isVisitor: !isInEventCircle,
            isDirectPayment: isVisitorWithoutCircle && event.isPaidEvent,
            initialReferralCode: DeepLinkService.instance.queuedReferralCode,
            title: isVisitorWithoutCircle
                ? (event.isPaidEvent ? 'Register & Pay' : 'Register as Visitor')
                : 'Request to Attend Event',
            subtitle: isVisitorWithoutCircle
                ? 'Select your business category and reason to proceed with registration.'
                : 'Submit a request for circle admin approval.',
            buttonLabel: isVisitorWithoutCircle
                ? (event.isPaidEvent ? 'Proceed to Pay' : 'Register & Join')
                : 'Submit Request',
            selectedCategory: _selectedCategory,
            onSelectCategory: !isInEventCircle
                ? () async {
                    if (_circleCategories.isEmpty &&
                        cId != null &&
                        cId.isNotEmpty) {
                      await _loadCircleCategories(cId);
                    }
                    if (!mounted) return;
                    showModalBottomSheet(
                      context: context,
                      isScrollControlled: true,
                      backgroundColor: Colors.transparent,
                      builder: (_) => EventCategoryPickerSheet(
                        categories: _circleCategories,
                        onSelected: (cat) {
                          setState(() => _selectedCategory = cat);
                          setModalState(() {});
                        },
                      ),
                    );
                  }
                : null,
            onSubmit: (reason, coupon, referralCode) async {
              Navigator.of(context).pop();

              if (referralCode.isNotEmpty) {
                DeepLinkService.instance.queueReferralCode(referralCode);
              }

              // Scenario 1: Visitor without any circle -> Direct Pay Now or Register
              if (isVisitorWithoutCircle) {
                if (event.isPaidEvent) {
                  _handlePayment(
                    context.read<EventDetailBloc>().state,
                    event,
                    referralCode: referralCode.isNotEmpty ? referralCode : null,
                  );
                  return;
                }
              }

              // Scenario 3: Cross-Circle Member -> Join request to circle admin
              if (event.actionButton?.isSendRequest == true ||
                  (!isInEventCircle && hasAnyJoinedCircle)) {
                try {
                  final repo = context.read<EventsRepository>();
                  await repo.joinRequestEvent(
                    event.eventId,
                    note: reason.isNotEmpty ? reason : null,
                  );
                  if (!mounted) return;
                  AppSnackBar.showSuccess(
                    context,
                    'Join request sent to circle admin.',
                  );
                  if (widget.event.isSpeedNetworking ||
                      widget.event.actionButton?.isSpeedNetworking == true) {
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      if (!mounted) return;
                      Navigator.of(context).pushReplacementNamed(
                        AppRoutes.speedNetworkingLobby,
                        arguments: {
                          'eventId': widget.event.eventId,
                          'initialEvent': speedNetworkingEventFromEventEntity(
                            widget.event,
                          ),
                        },
                      );
                    });
                    return;
                  }

                  context.read<EventDetailBloc>().add(
                    LoadEventDetailEvent(
                      eventId: event.eventId,
                      occurrenceId: event.occurrenceId,
                      isRefresh: true,
                    ),
                  );
                } catch (e) {
                  if (!mounted) return;
                  AppSnackBar.showError(
                    context,
                    e.toString().replaceFirst('Exception: ', ''),
                  );
                }
                return;
              }

              if (event.isPaidEvent) {
                final gstResult = await GstPromptSheet.ensureBeforePayment(
                  context,
                );
                if (!gstResult.proceed || !mounted) return;
                _gstPromptHandledForCurrentCheckout = true;
              }

              final occId =
                  (event.occurrenceId.trim().isNotEmpty &&
                      event.occurrenceId.trim() != event.eventId)
                  ? event.occurrenceId.trim()
                  : (context
                            .read<EventDetailBloc>()
                            .state
                            .event
                            ?.occurrenceId
                            .trim() ??
                        '');
              if (widget.event.isSpeedNetworking ||
                  widget.event.actionButton?.isSpeedNetworking == true) {
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (!mounted) return;
                  Navigator.of(context).pushReplacementNamed(
                    AppRoutes.speedNetworkingLobby,
                    arguments: {
                      'eventId': widget.event.eventId,
                      'initialEvent': speedNetworkingEventFromEventEntity(
                        widget.event,
                      ),
                    },
                  );
                });
                return;
              }

              context.read<EventDetailBloc>().add(
                AttendEventEvent(
                  eventId: event.eventId,
                  occurrenceId: occId,
                  couponCode: coupon.isNotEmpty ? coupon : null,
                  reason: reason.isNotEmpty ? reason : null,
                  categoryId: !isInEventCircle ? _selectedCategory?.id : null,
                ),
              );
            },
          );
        },
      ),
    );
  }

  Future<void> _handlePayment(
    EventDetailState state,
    EventEntity currentEvent, {
    String? referralCode,
  }) async {
    final shouldCheckGst = !_gstPromptHandledForCurrentCheckout;
    _gstPromptHandledForCurrentCheckout = false;

    if (shouldCheckGst) {
      final gstResult = await GstPromptSheet.ensureBeforePayment(context);
      if (!gstResult.proceed || !mounted) return;
    }

    if (currentEvent.actionButton?.isPayNow == true) {
      try {
        final repo = context.read<EventsRepository>();
        final profile = context.read<ProfileBloc>().state.profile;
        final effectiveRefCode =
            (referralCode != null && referralCode.trim().isNotEmpty)
            ? referralCode.trim()
            : DeepLinkService.instance.queuedReferralCode;
        final orderData = await repo.createEventPaymentOrder(
          currentEvent.eventId,
          referralCode: effectiveRefCode,
        );
        final key = orderData['key_id']?.toString() ?? '';
        final orderId = orderData['order_id']?.toString() ?? '';
        final amount = orderData['amount'] ?? 0;
        final name = 'Peers Global';
        final description = currentEvent.title;

        if (orderId.isEmpty) {
          if (!mounted) return;
          AppSnackBar.showError(
            context,
            'Unable to generate payment order. Please try again.',
          );
          return;
        }

        if (!mounted) return;
        if (_openedPaymentOrderId == orderId) return;
        _openedPaymentOrderId = orderId;

        RazorpayService.instance.openCheckout(
          key: key,
          amount: amount,
          name: name,
          description: description,
          orderId: orderId,
          prefillName: profile?.displayName,
          prefillEmail: profile?.email,
          prefillContact: profile?.phone,
          onSuccess: (response) async {
            _openedPaymentOrderId = null;
            try {
              final ticket = await repo.verifyEventPayment(
                eventId: currentEvent.eventId,
                razorpayOrderId: response.orderId ?? orderId,
                razorpayPaymentId: response.paymentId ?? '',
                razorpaySignature: response.signature ?? '',
              );
              if (!mounted) return;
              AppSnackBar.showSuccess(
                context,
                'Payment verified successfully!',
              );
              if (widget.event.isSpeedNetworking ||
                  widget.event.actionButton?.isSpeedNetworking == true) {
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (!mounted) return;
                  Navigator.of(context).pushReplacementNamed(
                    AppRoutes.speedNetworkingLobby,
                    arguments: {
                      'eventId': widget.event.eventId,
                      'initialEvent': speedNetworkingEventFromEventEntity(
                        widget.event,
                      ),
                    },
                  );
                });
                return;
              }

              context.read<EventDetailBloc>().add(
                LoadEventDetailEvent(
                  eventId: currentEvent.eventId,
                  occurrenceId: currentEvent.occurrenceId,
                  isRefresh: true,
                ),
              );
              if (currentEvent.isSpeedNetworking ||
                  currentEvent.actionButton?.isSpeedNetworking == true) {
                _navigateToSpeedNetworking(currentEvent);
              } else {
                final ticketReg = EventRegistrationEntity(
                  registrationId: ticket.ticketId,
                  eventId: currentEvent.eventId,
                  occurrenceId: currentEvent.occurrenceId,
                  status: 'CONFIRMED',
                  qrCodeUrl: ticket.qrImageUrl,
                  qrToken: ticket.qrCodeData,
                  eventTitle: currentEvent.title,
                  location: currentEvent.location,
                  startAt: currentEvent.startAt,
                  endAt: currentEvent.endAt,
                );
                Navigator.pushNamed(
                  context,
                  AppRoutes.eventQrTicket,
                  arguments: ticketReg,
                );
              }
            } catch (e) {
              if (!mounted) return;
              AppSnackBar.showError(context, 'Payment verification failed: $e');
            }
          },
          onError: (response) {
            if (!mounted) return;
            _openedPaymentOrderId = null;
            AppSnackBar.showError(
              context,
              'Payment was not completed. You can retry payment anytime.',
            );
          },
        );
      } catch (e) {
        if (!mounted) return;
        AppSnackBar.showError(
          context,
          e.toString().replaceFirst('Exception: ', ''),
        );
      }
      return;
    }

    final regId =
        state.registration?.registrationId ??
        currentEvent.userRegistration?.registrationId ??
        '';
    final rzPayload = state.registration?.razorpayPayload;
    final rzOrderId =
        rzPayload?['order_id']?.toString() ??
        state.registration?.razorpayOrderId;

    if (rzPayload != null && rzOrderId != null && rzOrderId.isNotEmpty) {
      final key = rzPayload['key']?.toString() ?? '';
      final orderId = rzOrderId;
      final amount =
          rzPayload['amount'] ??
          ((double.tryParse(currentEvent.ticketPrice ?? '') ?? 0) * 100);
      final name = rzPayload['name']?.toString() ?? 'Peers Global';
      final description =
          rzPayload['description']?.toString() ?? currentEvent.title;
      final prefill = rzPayload['prefill'] as Map<String, dynamic>? ?? {};
      final notes = rzPayload['notes'] as Map<String, dynamic>?;

      if (!mounted) return;
      if (_openedPaymentOrderId == orderId) return;
      _openedPaymentOrderId = orderId;

      RazorpayService.instance.openCheckout(
        key: key,
        amount: amount,
        name: name,
        description: description,
        orderId: orderId,
        prefillName: prefill['name']?.toString(),
        prefillEmail: prefill['email']?.toString(),
        prefillContact: prefill['contact']?.toString(),
        notes: notes,
        onSuccess: (response) {
          debugPrint('🎯 [EVENT DETAIL] Razorpay Payment Success Triggered:');
          debugPrint('   - Reg ID: $regId');
          debugPrint('   - Order ID: ${response.orderId ?? orderId}');
          debugPrint('   - Payment ID: ${response.paymentId}');
          debugPrint('   - Signature: ${response.signature}');
          if (!mounted) return;
          _openedPaymentOrderId = null;
          if (widget.event.isSpeedNetworking ||
              widget.event.actionButton?.isSpeedNetworking == true) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (!mounted) return;
              Navigator.of(context).pushReplacementNamed(
                AppRoutes.speedNetworkingLobby,
                arguments: {
                  'eventId': widget.event.eventId,
                  'initialEvent': speedNetworkingEventFromEventEntity(
                    widget.event,
                  ),
                },
              );
            });
            return;
          }

          context.read<EventDetailBloc>().add(
            VerifyEventPaymentEvent(
              registrationId: regId,
              orderId: response.orderId ?? orderId,
              paymentId: response.paymentId ?? '',
              signature: response.signature ?? '',
            ),
          );
        },
        onError: (response) {
          if (!mounted) return;
          _openedPaymentOrderId = null;
          AppSnackBar.showError(
            context,
            'Payment was not completed. You can retry payment anytime.',
          );
        },
      );
      return;
    }

    final url =
        state.registration?.paymentUrl ??
        state.registration?.checkoutUrl ??
        currentEvent.userRegistration?.checkoutUrl;
    if (url != null && url.trim().isNotEmpty) {
      final uri = Uri.parse(url.trim());
      try {
        final launched = await launchUrl(
          uri,
          mode: LaunchMode.externalApplication,
        );
        if (!launched) {
          await launchUrl(uri, mode: LaunchMode.platformDefault);
        }
      } catch (_) {
        try {
          await launchUrl(uri, mode: LaunchMode.inAppBrowserView);
        } catch (e) {
          if (mounted) {
            AppSnackBar.showError(context, 'Unable to open payment link: $e');
          }
        }
      }

      if (regId.isNotEmpty && mounted) {
        if (widget.event.isSpeedNetworking ||
            widget.event.actionButton?.isSpeedNetworking == true) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) return;
            Navigator.of(context).pushReplacementNamed(
              AppRoutes.speedNetworkingLobby,
              arguments: {
                'eventId': widget.event.eventId,
                'initialEvent': speedNetworkingEventFromEventEntity(
                  widget.event,
                ),
              },
            );
          });
          return;
        }

        context.read<EventDetailBloc>().add(PollPaymentStatusEvent(regId));
      }
      return;
    }

    // Fallback: Re-trigger attend/registration to generate payment order
    _handleAttend(currentEvent);
  }

  void _navigateToQr(
    EventDetailState state,
    EventEntity currentEvent, {
    bool isInEventCircle = false,
  }) {
    final unifiedTicket = currentEvent.userContext?.ticket;
    if (unifiedTicket != null) {
      final ticket = EventRegistrationEntity(
        registrationId: unifiedTicket.ticketId,
        eventId: currentEvent.eventId,
        occurrenceId: currentEvent.occurrenceId,
        status: currentEvent.userContext?.status ?? 'CONFIRMED',
        qrCodeUrl: unifiedTicket.qrImageUrl,
        qrToken: unifiedTicket.qrCodeData,
        eventTitle: currentEvent.title,
        location: currentEvent.location,
        startAt: currentEvent.startAt,
        endAt: currentEvent.endAt,
        ticketPrice: currentEvent.pricing?.applicablePrice != null
            ? currentEvent.pricing!.applicablePrice.toString()
            : currentEvent.ticketPrice,
      );
      Navigator.pushNamed(context, AppRoutes.eventQrTicket, arguments: ticket);
      return;
    }
    final userReg = currentEvent.userRegistration;
    final reg = state.registration;

    final isPaidEvent = currentEvent.isPaidEvent;
    final paymentStatus = (reg?.paymentStatus ?? userReg?.paymentStatus ?? '')
        .toLowerCase()
        .trim();
    final isPaid = paymentStatus == 'paid' || paymentStatus == 'success';

    final isPendingApproval =
        (reg != null && reg.isPendingApproval) ||
        (userReg != null &&
            (userReg.status == 'requested' ||
                userReg.status == 'pending' ||
                userReg.status == 'pending_approval' ||
                userReg.status == 'pending_request'));

    if (isPendingApproval) {
      AppSnackBar.showInfo(
        context,
        'Your attendance request is pending admin approval.',
      );
      return;
    }

    if (!isInEventCircle && isPaidEvent && !isPaid) {
      AppSnackBar.showError(
        context,
        'Please complete the event fee payment to access your QR pass.',
      );
      _handlePayment(state, currentEvent);
      return;
    }

    final isConfirmed =
        (reg?.isConfirmed == true) || (userReg != null && userReg.isRegistered);

    if (!isConfirmed && (userReg == null && reg == null)) {
      AppSnackBar.showError(
        context,
        'You have not registered for this event yet.',
      );
      return;
    }

    final String effectiveRegId;
    if (reg != null && reg.registrationId.isNotEmpty) {
      effectiveRegId = reg.registrationId;
    } else if (userReg != null &&
        userReg.registrationId != null &&
        userReg.registrationId!.isNotEmpty) {
      effectiveRegId = userReg.registrationId!;
    } else {
      AppSnackBar.showError(
        context,
        'Registration record not found. Please register first.',
      );
      return;
    }

    final String? effectiveEventId;
    if (reg != null && reg.eventId != null && reg.eventId!.isNotEmpty) {
      effectiveEventId = reg.eventId;
    } else if (currentEvent.eventId.isNotEmpty) {
      effectiveEventId = currentEvent.eventId;
    } else if (userReg != null &&
        userReg.eventId != null &&
        userReg.eventId!.isNotEmpty) {
      effectiveEventId = userReg.eventId;
    } else {
      effectiveEventId = null;
    }

    final String? effectiveOccId;
    if (reg != null &&
        reg.occurrenceId != null &&
        reg.occurrenceId!.isNotEmpty) {
      effectiveOccId = reg.occurrenceId;
    } else if (currentEvent.occurrenceId.isNotEmpty) {
      effectiveOccId = currentEvent.occurrenceId;
    } else if (userReg != null &&
        userReg.occurrenceId != null &&
        userReg.occurrenceId!.isNotEmpty) {
      effectiveOccId = userReg.occurrenceId;
    } else {
      effectiveOccId = null;
    }

    final String effectiveStatus;
    if (reg != null && reg.status.isNotEmpty) {
      effectiveStatus = reg.status;
    } else if (userReg != null &&
        userReg.status != null &&
        userReg.status!.isNotEmpty) {
      effectiveStatus = userReg.status!;
    } else {
      effectiveStatus = 'confirmed';
    }

    final String? effectiveLocation;
    if (reg != null && reg.location != null && reg.location!.isNotEmpty) {
      effectiveLocation = reg.location;
    } else if (currentEvent.location != null &&
        currentEvent.location!.isNotEmpty) {
      effectiveLocation = currentEvent.location;
    } else if (userReg != null &&
        userReg.location != null &&
        userReg.location!.isNotEmpty) {
      effectiveLocation = userReg.location;
    } else {
      effectiveLocation = null;
    }

    final String effectiveTitle;
    if (reg != null && reg.eventTitle != null && reg.eventTitle!.isNotEmpty) {
      effectiveTitle = reg.eventTitle!;
    } else if (currentEvent.title.isNotEmpty) {
      effectiveTitle = currentEvent.title;
    } else if (userReg != null &&
        userReg.eventTitle != null &&
        userReg.eventTitle!.isNotEmpty) {
      effectiveTitle = userReg.eventTitle!;
    } else {
      effectiveTitle = 'Peers Event';
    }

    final String? effectiveTicketPrice;
    if (reg != null && reg.ticketPrice != null && reg.ticketPrice!.isNotEmpty) {
      effectiveTicketPrice = reg.ticketPrice;
    } else {
      effectiveTicketPrice = currentEvent.ticketPrice;
    }

    final ticket = EventRegistrationEntity(
      registrationId: effectiveRegId,
      eventId: effectiveEventId,
      occurrenceId: effectiveOccId,
      status: effectiveStatus,
      qrToken: reg?.qrToken ?? userReg?.qrToken,
      qrCodeUrl: reg?.qrCodeUrl ?? userReg?.qrCodeUrl,
      paymentUrl: reg?.paymentUrl ?? userReg?.checkoutUrl,
      attendeeName: reg?.attendeeName ?? userReg?.attendeeName,
      ticketPrice: effectiveTicketPrice,
      location: effectiveLocation,
      eventTitle: effectiveTitle,
      startAt: reg?.startAt ?? currentEvent.startAt ?? userReg?.startAt,
      endAt: reg?.endAt ?? currentEvent.endAt,
      invoicePdfUrl: reg?.invoicePdfUrl,
      zohoInvoiceNumber: reg?.zohoInvoiceNumber,
    );

    Navigator.pushNamed(context, AppRoutes.eventQrTicket, arguments: ticket);
  }
}
