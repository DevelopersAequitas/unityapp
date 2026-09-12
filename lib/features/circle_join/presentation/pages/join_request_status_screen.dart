import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:unity/services/firebase_analytics_service.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/services/access_control_service.dart';
import 'package:unity/core/constants/app_environment.dart';
import 'package:unity/features/subscription/presentation/screens/subscription_screen.dart';
import '../../domain/entities/join_request_status.dart';
import '../bloc/circle_join_status_bloc.dart';

class JoinRequestStatusScreen extends StatefulWidget {
  final String requestId;
  final String circleName;

  const JoinRequestStatusScreen({
    super.key,
    required this.requestId,
    required this.circleName,
  });

  @override
  State<JoinRequestStatusScreen> createState() =>
      _JoinRequestStatusScreenState();
}

class _JoinRequestStatusScreenState extends State<JoinRequestStatusScreen> {
  Timer? _pollingTimer;

  @override
  void initState() {
    super.initState();
    FirebaseAnalyticsService.logScreenView(
      screenName: 'JoinRequestStatusScreen',
    );
    FirebaseAnalyticsService.logEvent(
      name: 'join_request_status_opened',
      parameters: {
        'request_id': widget.requestId,
        'circle_name': widget.circleName,
      },
    );

    // Initial fetch
    context.read<CircleJoinStatusBloc>().add(
      FetchStatusEvent(widget.requestId),
    );

    // Setup polling every 10 seconds
    _pollingTimer = Timer.periodic(const Duration(seconds: 10), (timer) {
      final state = context.read<CircleJoinStatusBloc>().state;
      if (state.request != null) {
        final req = state.request!;
        final bool isApproved = req.status == JoinRequestStatus.approved ||
            (AppEnvironment.product == Product.fampreneur &&
                (req.cdApproval?.status == 'approved' ||
                    req.idApproval?.status == 'approved' ||
                    req.status == JoinRequestStatus.pendingCircleFee));

        final bool isRejected = req.isRejected ||
            req.status == JoinRequestStatus.rejected ||
            (AppEnvironment.product == Product.fampreneur &&
                (req.cdApproval?.status == 'rejected' ||
                    req.idApproval?.status == 'rejected'));

        if (isApproved) {
          FirebaseAnalyticsService.logEvent(
            name: 'request_approved',
            parameters: {'request_id': widget.requestId},
          );
          timer.cancel();
          return;
        } else if (isRejected) {
          FirebaseAnalyticsService.logEvent(
            name: 'request_rejected',
            parameters: {'request_id': widget.requestId},
          );
          timer.cancel();
          return;
        }
      }
      context.read<CircleJoinStatusBloc>().add(
        FetchStatusEvent(widget.requestId, silent: true),
      );
    });
  }

  @override
  void dispose() {
    _pollingTimer?.cancel();
    super.dispose();
  }

  Future<void> _handlePayment(PaymentEntity payment) async {
    await AccessControlService.refreshFromServerIfPossible();

    if (AccessControlService.isFreePeer) {
      if (!mounted) return;
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Text(
            'Pro Membership Required',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          content: const Text(
            'Before paying circle fee, you should become a Global Peer Pro (1 Year) member first.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColor.primary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              onPressed: () {
                Navigator.pop(ctx);
                Navigator.push(
                  context,
                  SubscriptionScreen.route(hideMonthlyPlans: true),
                );
              },
              child: const Text('Upgrade to Pro'),
            ),
          ],
        ),
      );
      return;
    }

    if (payment.paymentUrl == null || payment.paymentUrl!.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Payment URL is not available.')),
      );
      return;
    }

    final uri = Uri.parse(payment.paymentUrl!);
    FirebaseAnalyticsService.logEvent(
      name: 'payment_clicked',
      parameters: {
        'request_id': widget.requestId,
        'amount': payment.amount,
        'currency': payment.currency,
      },
    );

    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not launch payment gateway.')),
        );
      }
    }
  }

  @override
  @override
  Widget build(BuildContext context) {
    final bool isFem = AppEnvironment.product == Product.fampreneur;

    return BlocConsumer<CircleJoinStatusBloc, CircleJoinStatusState>(
      listener: (context, state) {
        if (state.error != null && !state.fetchingStatus) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(state.error!),
              backgroundColor: AppColor.error,
            ),
          );
        }
      },
      builder: (context, state) {
        final request = state.request;
        final bool isApproved = request != null &&
            (request.status == JoinRequestStatus.approved ||
                (isFem &&
                    (request.cdApproval?.status == 'approved' ||
                        request.idApproval?.status == 'approved' ||
                        request.status == JoinRequestStatus.pendingCircleFee)));

        final bool isRejected = request != null &&
            (request.isRejected ||
                request.status == JoinRequestStatus.rejected ||
                (isFem &&
                    (request.cdApproval?.status == 'rejected' ||
                        request.idApproval?.status == 'rejected')));

        return Scaffold(
          backgroundColor: AppColor.backgroundLight,
          appBar: AppBar(
            title: Text(
              'Join ${widget.circleName}',
              style: AppTypography.title.bold.copyWith(
                color: AppColor.textHeading,
              ),
            ),
            centerTitle: true,
            backgroundColor: Colors.transparent,
            elevation: 0,
            leading: IconButton(
              icon: Icon(
                Icons.arrow_back_ios_new_rounded,
                color: AppColor.textHeading,
              ),
              onPressed: () => Navigator.of(context).pop(),
            ),
          ),
          body: state.isLoading
              ? _buildSkeletonLoader()
              : request == null
              ? _buildErrorState(state.error ?? 'Request not found', isFem)
              : RefreshIndicator(
                  onRefresh: () async {
                    context.read<CircleJoinStatusBloc>().add(
                      FetchStatusEvent(widget.requestId),
                    );
                  },
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (isApproved)
                          _buildApprovedCard(isFem)
                        else if (isRejected)
                          _buildRejectedCard(request.rejection, isFem)
                        else
                          _buildStatusHeader(request, isFem),
                        const SizedBox(height: 24),
                        _buildTimeline(
                          request,
                          isFem,
                          isApproved: isApproved,
                          isRejected: isRejected,
                        ),
                        const SizedBox(height: 24),
                        if (!isFem &&
                            request.payment?.required == true &&
                            !isApproved &&
                            !isRejected)
                          _buildPaymentCard(request, request.payment!),
                      ],
                    ),
                  ),
                ),
        );
      },
    );
  }

  Widget _buildStatusHeader(JoinRequestStatusEntity request, bool isFem) {
    final String title = isFem
        ? (request.status == JoinRequestStatus.approved
            ? 'Approved'
            : request.isRejected
            ? 'Rejected'
            : 'Pending Admin Approval')
        : request.statusLabel;

    final String subtitle = isFem
        ? (request.status == JoinRequestStatus.approved
            ? 'Welcome to the Chapter! 🎉'
            : request.isRejected
            ? 'Your request was rejected by admin.'
            : 'Your request has been submitted to the admin for review.')
        : request.status.description;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: request.status.color.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              request.status.icon,
              color: request.status.color,
              size: 28,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTypography.titleSmall.bold.copyWith(
                    color: AppColor.textHeading,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: AppTypography.bodySmall.copyWith(
                    color: AppColor.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ).animate().fadeIn(duration: 300.ms).slideY(begin: 0.1);
  }

  Widget _buildApprovedCard(bool isFem) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppColor.primary.withValues(alpha: 0.15),
            Colors.green.withValues(alpha: 0.05),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColor.primary.withValues(alpha: 0.2)),
      ),
      child: Column(
        children: [
          const Icon(Icons.check_circle_rounded, color: Colors.green, size: 72)
              .animate()
              .scale(delay: 200.ms, duration: 400.ms, curve: Curves.elasticOut),
          const SizedBox(height: 20),
          Text(
            isFem ? 'Welcome to the Chapter! 🎉' : 'Welcome to the Circle! 🎉',
            style: AppTypography.title.bold.copyWith(
              color: AppColor.textHeading,
              fontSize: 22,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            isFem
                ? 'Your join request has been approved and your membership is now fully active. Connect, collaborate, and empower!'
                : 'Your join request has been approved and your membership is now fully active. Connect, collaborate, and empower!',
            style: AppTypography.body.copyWith(color: AppColor.textSecondary),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).pop(true);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColor.primary,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              elevation: 0,
            ),
            child: Text('Get Started', style: AppTypography.button),
          ),
        ],
      ),
    ).animate().fadeIn(duration: 400.ms);
  }

  Widget _buildRejectedCard(RejectionEntity? rejection, bool isFem) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColor.error.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColor.error.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.cancel_rounded, color: AppColor.error, size: 24),
              const SizedBox(width: 10),
              Text(
                isFem ? 'Chapter Join Request Rejected' : 'Join Request Rejected',
                style: AppTypography.titleSmall.bold.copyWith(
                  color: AppColor.error,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            rejection?.reason ??
                (isFem
                    ? 'Your application did not meet the criteria for this chapter.'
                    : 'Your application did not meet the criteria for this circle.'),
            style: AppTypography.body.copyWith(color: AppColor.textPrimary),
          ),
          if (rejection?.rejectedBy?.name != null &&
              rejection!.rejectedBy!.name.isNotEmpty) ...[
            const SizedBox(height: 12),
            Divider(color: AppColor.borderLight),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Rejected By:',
                  style: AppTypography.labelSmall.copyWith(
                    color: AppColor.textSecondary,
                  ),
                ),
                Text(
                  rejection!.rejectedBy!.name,
                  style: AppTypography.labelSmall.bold.copyWith(
                    color: AppColor.textHeading,
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: () => Navigator.of(context).pop(),
              style: OutlinedButton.styleFrom(
                side: BorderSide(color: AppColor.primary),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
              child: Text(
                isFem ? 'Explore Other Chapters' : 'Explore Other Circles',
                style: AppTypography.button.copyWith(
                  color: AppColor.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    ).animate().shake(duration: 500.ms);
  }

  Widget _buildTimeline(
    JoinRequestStatusEntity request,
    bool isFem, {
    bool isApproved = false,
    bool isRejected = false,
  }) {
    if (isFem) {
      final adminApproved = isApproved;
      final adminRejected = isRejected;

      return Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.02),
              blurRadius: 10,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Application Progress',
              style: AppTypography.titleSmall.bold.copyWith(
                color: AppColor.textHeading,
              ),
            ),
            const SizedBox(height: 24),
            _TimelineStep(
              title: 'Request Submitted',
              subtitle: 'Application sent successfully',
              status: 'completed',
              icon: Icons.send_rounded,
            ),
            _TimelineStep(
              title: 'Admin Approval',
              subtitle: adminApproved
                  ? 'Approved by Admin'
                  : adminRejected
                  ? 'Rejected by Admin'
                  : 'Under review by Admin',
              status: adminApproved
                  ? 'completed'
                  : adminRejected
                  ? 'rejected'
                  : 'in_progress',
              icon: Icons.admin_panel_settings_rounded,
            ),
            _TimelineStep(
              title: 'Chapter Membership Active',
              subtitle: adminApproved
                  ? 'Welcome to the chapter!'
                  : 'Final activation step',
              status: adminApproved ? 'completed' : 'inactive',
              icon: Icons.check_circle_rounded,
              isLast: true,
            ),
          ],
        ),
      );
    }

    // Non-Fempreneur (Peers Global Flow)
    final cdApproved = request.cdApproval?.status == 'approved';
    final cdRejected =
        (request.status == JoinRequestStatus.rejected || request.isRejected || isRejected) &&
        request.cdApproval?.status == 'rejected';
    final cdPending = request.status == JoinRequestStatus.pendingCd;

    final idApproved = request.idApproval?.status == 'approved';
    final idRejected =
        (request.status == JoinRequestStatus.rejected || request.isRejected || isRejected) &&
        request.idApproval?.status == 'rejected';
    final idPending = request.status == JoinRequestStatus.pendingId;

    final generalRejected =
        (request.status == JoinRequestStatus.rejected || request.isRejected || isRejected) &&
        !cdRejected &&
        !idRejected;
    final isCdRejected = cdRejected || (generalRejected && !cdApproved);
    final isIdRejected = idRejected || (generalRejected && cdApproved && !idApproved);

    final isPaid = request.payment?.status == 'paid';
    final paymentPending = request.status == JoinRequestStatus.pendingCircleFee;
    final hasFeePayment = request.payment?.required == true;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Application Progress',
            style: AppTypography.titleSmall.bold.copyWith(
              color: AppColor.textHeading,
            ),
          ),
          const SizedBox(height: 24),
          _TimelineStep(
            title: 'Request Submitted',
            subtitle: 'Application sent successfully',
            status: 'completed',
            icon: Icons.send_rounded,
          ),
          _TimelineStep(
            title: 'Circle Director Approval',
            subtitle: cdApproved
                ? 'Approved by ${request.cdApproval?.approvedBy?.name ?? 'Director'}'
                : isCdRejected
                ? 'Rejected'
                : cdPending
                ? 'Under review'
                : 'Waiting',
            status: cdApproved
                ? 'completed'
                : isCdRejected
                ? 'rejected'
                : cdPending
                ? 'in_progress'
                : 'inactive',
            icon: Icons.assignment_ind_rounded,
          ),
          _TimelineStep(
            title: 'Industry Director Approval',
            subtitle: idApproved
                ? 'Approved by ${request.idApproval?.approvedBy?.name ?? 'Director'}'
                : isIdRejected
                ? 'Rejected'
                : idPending
                ? 'Under review'
                : 'Waiting',
            status: idApproved
                ? 'completed'
                : isIdRejected
                ? 'rejected'
                : idPending
                ? 'in_progress'
                : 'inactive',
            icon: Icons.business_rounded,
          ),
          if (hasFeePayment)
            _TimelineStep(
              title: 'Circle Fee Payment',
              subtitle: isPaid
                  ? 'Payment successful'
                  : paymentPending
                  ? 'Awaiting fee payment'
                  : 'Waiting',
              status: isPaid
                  ? 'completed'
                  : paymentPending
                  ? 'in_progress'
                  : 'inactive',
              icon: Icons.payment_rounded,
            ),
          _TimelineStep(
            title: 'Membership Active',
            subtitle: isApproved
                ? 'Welcome to the circle!'
                : 'Final activation step',
            status: isApproved ? 'completed' : 'inactive',
            icon: Icons.check_circle_rounded,
            isLast: true,
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentCard(
    JoinRequestStatusEntity request,
    PaymentEntity payment,
  ) {
    final isPaid = payment.status == 'paid';
    final cdApproved = request.cdApproval?.status == 'approved';
    final idApproved = request.idApproval?.status == 'approved';
    final bothApproved = cdApproved && idApproved;
    final hasPaymentUrl =
        payment.paymentUrl != null && payment.paymentUrl!.trim().isNotEmpty;
    final canPay = bothApproved && hasPaymentUrl;

    String btnText = 'Waiting for Approval';
    String descText = 'Waiting for approval before payment.';

    if (isPaid) {
      // Handled separately below in UI
    } else if (!bothApproved) {
      btnText = 'Waiting for Approval';
      descText = 'Waiting for approval before payment.';
    } else if (!hasPaymentUrl) {
      btnText = 'Waiting for Payment Link';
      descText = 'Approved! Payment link will be generated soon.';
    } else {
      btnText = payment.buttonLabel.isNotEmpty
          ? payment.buttonLabel
          : 'Pay Now';
      descText = 'Approved! Please complete the admission fee payment.';
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Circle Admission Fee',
                style: AppTypography.titleSmall.bold.copyWith(
                  color: AppColor.textHeading,
                ),
              ),
              if (isPaid)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.green.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    'Paid',
                    style: AppTypography.labelSmall.bold.copyWith(
                      color: Colors.green,
                    ),
                  ),
                )
              else
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.amber.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    'Unpaid',
                    style: AppTypography.labelSmall.bold.copyWith(
                      color: Colors.amber[800],
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Amount to Pay:',
                style: AppTypography.body.copyWith(
                  color: AppColor.textSecondary,
                ),
              ),
              Text(
                '${payment.currency} ${payment.amount.toStringAsFixed(2)}',
                style: AppTypography.title.bold.copyWith(
                  color: AppColor.textHeading,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          if (isPaid)
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.check_circle_outline_rounded,
                  color: Colors.green,
                  size: 18,
                ),
                const SizedBox(width: 6),
                Text(
                  'Payment Completed',
                  style: AppTypography.bodySmall.bold.copyWith(
                    color: Colors.green,
                  ),
                ),
              ],
            )
          else ...[
            ElevatedButton(
              onPressed: canPay ? () => _handlePayment(payment) : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColor.primary,
                foregroundColor: Colors.white,
                minimumSize: const Size(double.infinity, 48),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                elevation: 0,
                disabledBackgroundColor: AppColor.primary.withValues(
                  alpha: 0.3,
                ),
              ),
              child: Text(btnText, style: AppTypography.button),
            ),
            const SizedBox(height: 10),
            Center(
              child: Text(
                descText,
                style: AppTypography.captionSmall.copyWith(
                  color: AppColor.textSecondary,
                ),
              ),
            ),
          ],
        ],
      ),
    ).animate().fadeIn(duration: 400.ms);
  }

  Widget _buildSkeletonLoader() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        children: [
          Container(
                height: 80,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                ),
              )
              .animate(onPlay: (controller) => controller.repeat())
              .shimmer(duration: 1200.ms),
          const SizedBox(height: 24),
          Container(
                height: 300,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                ),
              )
              .animate(onPlay: (controller) => controller.repeat())
              .shimmer(duration: 1200.ms),
        ],
      ),
    );
  }

  Widget _buildErrorState(String error, bool isFem) {
    final bool isNotFound =
        error.toLowerCase().contains('not found') ||
        error.toLowerCase().contains('expired');

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              isNotFound
                  ? Icons.timer_off_outlined
                  : Icons.error_outline_rounded,
              color: isNotFound ? Colors.orange.shade700 : AppColor.error,
              size: 64,
            ),
            const SizedBox(height: 16),
            Text(
              isNotFound ? 'Joining Request Expired' : 'Failed to Load Details',
              style: AppTypography.titleSmall.bold.copyWith(
                color: AppColor.textHeading,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              isNotFound
                  ? (isFem
                      ? 'This chapter joining request has expired or was removed by the administrator. You can submit a new joining request.'
                      : 'This circle joining request has expired or was removed by the administrator. You can submit a new joining request.')
                  : error,
              style: AppTypography.bodySmall.copyWith(
                color: AppColor.textSecondary,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                OutlinedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  style: OutlinedButton.styleFrom(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    side: BorderSide(color: AppColor.borderDark),
                  ),
                  child: const Text('Go Back'),
                ),
                const SizedBox(width: 12),
                ElevatedButton(
                  onPressed: () {
                    if (isNotFound) {
                      Navigator.of(context).pop();
                    } else {
                      context.read<CircleJoinStatusBloc>().add(
                        FetchStatusEvent(widget.requestId),
                      );
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColor.primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Text(isNotFound ? 'Close & Re-apply' : 'Try Again'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _TimelineStep extends StatelessWidget {
  final String title;
  final String subtitle;
  final String status; // 'completed', 'in_progress', 'inactive', 'rejected'
  final IconData icon;
  final bool isLast;

  const _TimelineStep({
    required this.title,
    required this.subtitle,
    required this.status,
    required this.icon,
    this.isLast = false,
  });

  @override
  Widget build(BuildContext context) {
    final isCompleted = status == 'completed';
    final isInProgress = status == 'in_progress';
    final isRejected = status == 'rejected';

    final Color dotColor = isCompleted
        ? Colors.green
        : isInProgress
        ? AppColor.primary
        : isRejected
        ? AppColor.error
        : const Color(0xFFCBD5E1);

    final Color lineColor = isCompleted
        ? Colors.green
        : const Color(0xFFE2E8F0);

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Indicator & Connector Line
          Column(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: dotColor.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: dotColor,
                    width: isInProgress ? 2 : 1,
                  ),
                ),
                child: Center(
                  child: Icon(
                    isCompleted
                        ? Icons.check_rounded
                        : isRejected
                        ? Icons.close_rounded
                        : icon,
                    size: 16,
                    color: dotColor,
                  ),
                ),
              ),
              if (!isLast)
                Expanded(child: Container(width: 2, color: lineColor)),
            ],
          ),
          const SizedBox(width: 16),
          // Content
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTypography.body.copyWith(
                    fontWeight: isCompleted || isInProgress
                        ? FontWeight.w700
                        : FontWeight.w500,
                    color: isCompleted || isInProgress
                        ? AppColor.textHeading
                        : const Color(0xFF64748B),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: AppTypography.captionSmall.copyWith(
                    color: isRejected
                        ? AppColor.error
                        : isCompleted
                        ? AppColor.textSecondary
                        : const Color(0xFF94A3B8),
                  ),
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
