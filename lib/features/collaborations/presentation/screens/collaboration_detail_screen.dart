import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:iconsax/iconsax.dart';
import 'package:intl/intl.dart';
import 'package:unity/features/profile/presentation/bloc/profile_bloc.dart';
import 'package:unity/features/profile/presentation/bloc/profile_state.dart';
import 'package:unity/shared_widgets/app_snackbar.dart';
import 'package:unity/shared_widgets/primary_pill_button.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:share_plus/share_plus.dart';
import '../../domain/entities/collaboration.dart';
import '../bloc/collaborations_bloc.dart';
import '../bloc/collaborations_event.dart';
import '../bloc/collaborations_state.dart';
import 'package:unity/services/access_control_service.dart';
import 'package:unity/features/subscription/presentation/screens/subscription_screen.dart';

class CollaborationDetailScreen extends StatelessWidget {
  final Collaboration collaboration;

  const CollaborationDetailScreen({super.key, required this.collaboration});

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<CollaborationsBloc, CollaborationsState>(
      listener: (context, state) {
        if (state is CollaborationSuccess) {
          if (AccessControlService.isFreePeer) {
            Navigator.pop(context);
            Navigator.push(context, SubscriptionScreen.route());
          } else {
            AppSnackBar.showSuccess(context, state.message);
            Navigator.pop(context);
          }
        } else if (state is CollaborationsError) {
          AppSnackBar.showError(context, state.message);
        }
      },
      builder: (context, state) {
        return Scaffold(
          backgroundColor: AppColor.backgroundLight,
          appBar: SharedAppBar(
            titleText: 'Collaboration Details',
            actions: [
              IconButton(
                icon: const Icon(Iconsax.share),
                onPressed: () {
                  SharePlus.instance.share(
                    ShareParams(
                      text: 'Check out this collaboration opportunity: ${collaboration.title} on Peers Global Unity!\n\n${collaboration.description}',
                    ),
                  );
                },
              ),
            ],
          ),
          body: Stack(
            children: [
              SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildUserSection(context),
                    const SizedBox(height: 24),
                    const Divider(),
                    const SizedBox(height: 24),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            collaboration.title,
                            style: AppTypography.title.bold,
                          ),
                        ),
                        _buildStatusBadge(),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Posted on ${DateFormat('MMM dd, yyyy').format(DateTime.parse(collaboration.postedAt))}',
                      style: AppTypography.caption,
                    ),
                    const SizedBox(height: 24),
                    _buildInfoChips(),
                    const SizedBox(height: 24),
                    Text('Description', style: AppTypography.titleSmall.bold),
                    const SizedBox(height: 8),
                    Text(collaboration.description, style: AppTypography.body),
                    const SizedBox(height: 24),
                    _buildAdditionalDetails(),
                    const SizedBox(height: 48),
                    BlocBuilder<ProfileBloc, ProfileState>(
                      builder: (context, profileState) {
                        final currentUserId = profileState is ProfileSuccess
                            ? profileState.profile.id
                            : null;
                        if (collaboration.isIncomplete &&
                            collaboration.user.id != currentUserId) {
                          return _buildAcceptButton(context);
                        }
                        return const SizedBox.shrink();
                      },
                    ),
                  ],
                ),
              ),
              if (state is CollaborationsLoading)
                Container(
                  color: Colors.black.withValues(alpha: 0.3),
                  child: Center(
                    child: CircularProgressIndicator(color: AppColor.primary),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildUserSection(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 50,
          height: 50,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AppColor.primary.withValues(alpha: 0.1),
            image: collaboration.user.profilePhotoUrl != null
                ? DecorationImage(
                    image: NetworkImage(collaboration.user.profilePhotoUrl!),
                    fit: BoxFit.cover,
                  )
                : null,
          ),
          child: collaboration.user.profilePhotoUrl == null
              ? Icon(Icons.person, size: 30, color: AppColor.primary)
              : null,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                collaboration.user.name,
                style: AppTypography.titleSmall.bold,
              ),
              Text(
                collaboration.user.city,
                style: AppTypography.caption.withColor(AppColor.textSecondary),
              ),
            ],
          ),
        ),
        if (collaboration.isVerified)
          Icon(Icons.verified, color: AppColor.primary, size: 20),
      ],
    );
  }

  Widget _buildStatusBadge() {
    final isCompleted = collaboration.isCompleted;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: isCompleted
            ? AppColor.success.withValues(alpha: 0.1)
            : AppColor.info.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        collaboration.completionStatus.toUpperCase(),
        style: AppTypography.labelSmall.semiBold.withColor(
          isCompleted ? AppColor.success : AppColor.info,
        ),
      ),
    );
  }

  Widget _buildInfoChips() {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        _buildInfoChip(
          Icons.category,
          collaboration.collaborationType.label,
          AppColor.primary,
        ),
        if (collaboration.industry != null)
          _buildInfoChip(
            Icons.business_center,
            collaboration.industry!.label,
            AppColor.info,
          ),
        _buildInfoChip(
          Icons.public,
          collaboration.scope.replaceAll('_', ' ').toUpperCase(),
          AppColor.warning,
        ),
        if (collaboration.preferredModel != null)
          _buildInfoChip(
            Icons.stars,
            collaboration.preferredModel!.replaceAll('_', ' ').toUpperCase(),
            AppColor.success,
          ),
      ],
    );
  }

  Widget _buildInfoChip(IconData icon, String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 6),
          Text(
            label,
            style: AppTypography.labelSmall.semiBold.withColor(color),
          ),
        ],
      ),
    );
  }

  Widget _buildAdditionalDetails() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Collaboration Context', style: AppTypography.titleSmall.bold),
        const SizedBox(height: 12),
        _buildDetailItem(
          'Business Stage',
          collaboration.businessStage.replaceAll('_', ' '),
        ),
        _buildDetailItem(
          'Years in Operation',
          collaboration.yearsInOperation.replaceAll('_', ' '),
        ),
        _buildDetailItem('Urgency', collaboration.urgency.replaceAll('_', ' ')),
        if (collaboration.countriesOfInterest != null &&
            collaboration.countriesOfInterest!.isNotEmpty)
          _buildDetailItem(
            'Countries of Interest',
            collaboration.countriesOfInterest!.join(', '),
          ),
      ],
    );
  }

  Widget _buildDetailItem(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Row(
        children: [
          Text('$label: ', style: AppTypography.bodySmall.bold),
          Text(value, style: AppTypography.bodySmall),
        ],
      ),
    );
  }

  Widget _buildAcceptButton(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: PrimaryPillButton(
        onPressed: () {
          context.read<CollaborationsBloc>().add(
            AcceptCollaborationEvent(collaboration.id),
          );
        },
        label: 'Accept',
        // isAnimated: true,
      ),
    );
  }
}
