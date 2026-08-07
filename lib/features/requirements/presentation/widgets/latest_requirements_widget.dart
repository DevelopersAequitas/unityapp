import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/services/access_control_service.dart';
import 'package:unity/widgets/subscription_bottom_sheet.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:intl/intl.dart';
import '../../domain/entities/requirement.dart';
import '../bloc/requirement_bloc.dart';
import '../bloc/requirement_event.dart';
import '../bloc/requirement_state.dart';
import '../screens/requirement_detail_screen.dart';
import 'package:unity/shared_widgets/error_state_view.dart';

class LatestRequirementsWidget extends StatefulWidget {
  const LatestRequirementsWidget({super.key});

  @override
  State<LatestRequirementsWidget> createState() =>
      _LatestRequirementsWidgetState();
}

class _LatestRequirementsWidgetState extends State<LatestRequirementsWidget> {
  List<Requirement> _cachedRequirements = [];

  @override
  void initState() {
    super.initState();
    context.read<RequirementBloc>().add(FetchIncompletedRequirementsEvent());
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<RequirementBloc, RequirementState>(
      listener: (context, state) {
        if (state is IncompletedRequirementsLoaded) {
          setState(() {
            _cachedRequirements = state.requirements;
          });
        }
      },
      builder: (context, state) {
        if (state is RequirementLoading && _cachedRequirements.isEmpty) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(20),
              child: CircularProgressIndicator(),
            ),
          );
        }

        if (state is RequirementError && _cachedRequirements.isEmpty) {
          return ErrorStateView(
            onRetry: () {
              context.read<RequirementBloc>().add(FetchIncompletedRequirementsEvent());
            },
          );
        }

        final displayRequirements = (state is IncompletedRequirementsLoaded)
            ? state.requirements
            : _cachedRequirements;

        if (displayRequirements.isEmpty) {
          return const SizedBox.shrink();
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: displayRequirements.length > 5 ? 5 : displayRequirements.length,
              itemBuilder: (context, index) {
                return _buildRequirementCard(context, displayRequirements[index]);
              },
            ),
          ],
        );
      },
    );
  }

  Widget _buildRequirementCard(BuildContext context, Requirement requirement) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColor.divider.withValues(alpha: 0.3)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: InkWell(
        onTap: () async {
          await AccessControlService.refreshFromServerIfPossible();
          if (AccessControlService.isFreePeer) {
            if (context.mounted) {
              await showSubscriptionBottomSheet(context);
            }
            return;
          }
          if (context.mounted) {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) =>
                    RequirementDetailScreen(requirement: requirement),
              ),
            ).then((_) {
              if (context.mounted) {
                context.read<RequirementBloc>().add(FetchIncompletedRequirementsEvent());
              }
            });
          }
        },
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          requirement.subject,
                          style: AppTypography.titleSmall.bold,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (requirement.user != null)
                          Text(
                            'by ${requirement.user!.fullName}',
                            style: AppTypography.captionSmall.withColor(
                              AppColor.primary,
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    DateFormat(
                      'MMM dd',
                    ).format(DateTime.parse(requirement.submittedAt)),
                    style: AppTypography.caption,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                requirement.description,
                style: AppTypography.bodyMedium.withColor(
                  AppColor.textSecondary,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  if (requirement.cityName != null) ...[
                    Icon(
                      Icons.location_on,
                      size: 14,
                      color: AppColor.iconSecondary,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      requirement.cityName!,
                      style: AppTypography.labelSmall.withColor(
                        AppColor.textSecondary,
                      ),
                    ),
                    const SizedBox(width: 12),
                  ],
                  if (requirement.category != null) ...[
                    Icon(
                      Icons.category,
                      size: 14,
                      color: AppColor.iconSecondary,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      requirement.category!,
                      style: AppTypography.labelSmall.withColor(
                        AppColor.textSecondary,
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
