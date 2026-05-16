import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import '../../domain/entities/collaboration.dart';
import '../bloc/collaborations_bloc.dart';
import '../bloc/collaborations_state.dart';
import '../screens/collaboration_detail_screen.dart';
import '../screens/incompleted_collaborations_screen.dart';

class LatestCollaborationsWidget extends StatefulWidget {
  const LatestCollaborationsWidget({super.key});

  @override
  State<LatestCollaborationsWidget> createState() =>
      _LatestCollaborationsWidgetState();
}

class _LatestCollaborationsWidgetState
    extends State<LatestCollaborationsWidget> {
  @override
  void initState() {
    super.initState();
    // No automatic fetch here to allow manual reload from parent
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<CollaborationsBloc, CollaborationsState>(
      builder: (context, state) {
        if (state is CollaborationsLoading) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(20),
              child: CircularProgressIndicator(),
            ),
          );
        }

        if (state is CollaborationsError) {
          return const SizedBox.shrink(); // Hide if error to avoid cluttering highlights
        }

        if (state is CollaborationHistoryLoaded) {
          final collaborations = state.collaborations;

          if (collaborations.isEmpty) {
            return const SizedBox.shrink();
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Collaboration Opportunities',
                    style: AppTypography.titleSmall.bold.withColor(
                      AppColor.textHeading,
                    ),
                  ),
                  TextButton(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) =>
                              const IncompletedCollaborationsScreen(),
                        ),
                      );
                    },
                    child: Text(
                      'View All',
                      style: AppTypography.labelSmall.withColor(
                        AppColor.primary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: collaborations.length > 3
                    ? 3
                    : collaborations.length,
                itemBuilder: (context, index) {
                  return _buildCollaborationCard(
                    context,
                    collaborations[index],
                  );
                },
              ),
            ],
          );
        }

        return const SizedBox.shrink();
      },
    );
  }

  Widget _buildCollaborationCard(
    BuildContext context,
    Collaboration collaboration,
  ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColor.divider.withValues(alpha: 0.1)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (ctx) => BlocProvider.value(
                value: context.read<CollaborationsBloc>(),
                child: CollaborationDetailScreen(collaboration: collaboration),
              ),
            ),
          );
        },
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColor.primary.withValues(alpha: 0.1),
                    ),
                    child: const Icon(
                      Icons.link,
                      size: 16,
                      color: AppColor.primary,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          collaboration.title,
                          style: AppTypography.bodySmall.bold,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          collaboration.collaborationType.label,
                          style: AppTypography.captionSmall.withColor(
                            AppColor.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.chevron_right,
                    size: 16,
                    color: AppColor.iconSecondary,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
