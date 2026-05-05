import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
import 'package:intl/intl.dart';
import '../../domain/entities/requirement.dart';
import '../bloc/requirement_bloc.dart';
import '../bloc/requirement_event.dart';
import '../bloc/requirement_state.dart';
import '../widgets/requirement_user_section.dart';
import '../widgets/requirement_info_chip.dart';
import '../widgets/requirement_attachments.dart';

class RequirementDetailScreen extends StatelessWidget {
  final Requirement requirement;
  final bool isOwner;

  const RequirementDetailScreen({
    super.key,
    required this.requirement,
    this.isOwner = false,
  });

  @override
  Widget build(BuildContext context) {
    return BlocListener<RequirementBloc, RequirementState>(
      listener: (context, state) {
        if (state is RequirementSuccess) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(state.message)));
          if (state.message.contains('completed')) {
            Navigator.pop(context);
          }
        } else if (state is RequirementError) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(state.message),
              backgroundColor: AppColor.error,
            ),
          );
        }
      },
      child: Scaffold(
        backgroundColor: AppColor.backgroundLight,
        appBar: SharedAppBar(title: const Text('Requirement Details')),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // User Details Section
              if (requirement.user != null) ...[
                RequirementUserSection(
                  user: requirement.user!,
                  isOwner: isOwner,
                ),
                const SizedBox(height: 24),
                const Divider(),
                const SizedBox(height: 24),
              ],

              // Header with Status
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      requirement.subject,
                      style: AppTypography.title.bold,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: requirement.isOpen
                          ? AppColor.successLight
                          : AppColor.textTertiary.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      requirement.status.toUpperCase(),
                      style: AppTypography.labelSmall.semiBold.withColor(
                        requirement.isOpen
                            ? AppColor.success
                            : AppColor.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'Submitted on ${DateFormat('MMM dd, yyyy').format(DateTime.parse(requirement.submittedAt))}',
                style: AppTypography.caption,
              ),
              const SizedBox(height: 24),

              // Chips for Category and Location
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (requirement.category != null)
                    RequirementInfoChip(
                      icon: Icons.category,
                      label: requirement.category!,
                      color: AppColor.primary,
                    ),
                  if (requirement.cityName != null)
                    RequirementInfoChip(
                      icon: Icons.location_on,
                      label:
                          '${requirement.cityName}${requirement.regionLabel != null ? ', ${requirement.regionLabel}' : ''}',
                      color: AppColor.info,
                    ),
                ],
              ),

              const SizedBox(height: 24),
              Text('Description', style: AppTypography.titleSmall.bold),
              const SizedBox(height: 8),
              Text(requirement.description, style: AppTypography.body),

              RequirementAttachments(media: requirement.media),

              const SizedBox(height: 48),

              // Owner Action Button: Mark as Completed
              if (isOwner && requirement.isOpen)
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {
                      context.read<RequirementBloc>().add(
                        CompleteRequirementEvent(requirement.id),
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColor.success,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Text(
                      'Mark as Completed',
                      style: AppTypography.button,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
