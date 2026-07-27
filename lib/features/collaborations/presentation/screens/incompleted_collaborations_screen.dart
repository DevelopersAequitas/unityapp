import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/features/profile/presentation/bloc/profile_bloc.dart';
import 'package:unity/features/profile/presentation/bloc/profile_state.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/services/api_service.dart';
import '../../data/datasources/collaborations_remote_data_source.dart';
import '../../data/repositories_impl/collaborations_repository_impl.dart';
import '../../domain/usecases/get_collaboration_types_usecase.dart';
import '../../domain/usecases/get_industries_tree_usecase.dart';
import '../../domain/usecases/submit_collaboration_usecase.dart';
import '../../domain/usecases/get_collaboration_history_usecase.dart';
import '../../domain/usecases/accept_collaboration_usecase.dart';
import '../bloc/collaborations_bloc.dart';
import '../bloc/collaborations_event.dart';
import '../bloc/collaborations_state.dart';
import '../widgets/collaboration_card.dart';
import 'collaboration_detail_screen.dart';
import 'package:unity/services/access_control_service.dart';
import 'package:unity/features/subscription/presentation/screens/subscription_screen.dart';

class IncompletedCollaborationsScreen extends StatelessWidget {
  final bool showAppBar;
  const IncompletedCollaborationsScreen({super.key, this.showAppBar = true});

  @override
  Widget build(BuildContext context) {
    Widget buildBody(BuildContext context) {
      return BlocBuilder<CollaborationsBloc, CollaborationsState>(
        builder: (context, state) {
          if (state is CollaborationsLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (state is CollaborationHistoryLoaded) {
            if (AccessControlService.isFreePeer) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.lock_outline_rounded,
                        size: 64,
                        color: AppColor.primary,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Premium Feature',
                        style: AppTypography.h3.copyWith(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Upgrade to premium to view other collaborations.',
                        textAlign: TextAlign.center,
                        style: AppTypography.bodyMedium.copyWith(color: AppColor.textSecondary),
                      ),
                      const SizedBox(height: 24),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColor.primary,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: () {
                          Navigator.push(context, SubscriptionScreen.route());
                        },
                        child: const Text('Upgrade Now'),
                      ),
                    ],
                  ),
                ),
              );
            }
            final collaborations = state.collaborations;
            if (collaborations.isEmpty) {
              return Center(
                child: Text(
                  'No open collaborations found.',
                  style: AppTypography.body.withColor(
                    AppColor.textSecondary,
                  ),
                ),
              );
            }

            return RefreshIndicator(
              onRefresh: () async {
                context.read<CollaborationsBloc>().add(
                  const FetchCollaborationHistoryEvent(),
                );
              },
              child: BlocBuilder<ProfileBloc, ProfileState>(
                builder: (context, profileState) {
                  final currentUserId = profileState is ProfileSuccess
                      ? profileState.profile.id
                      : null;

                  return ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: collaborations.length,
                    itemBuilder: (context, index) {
                      final collaboration = collaborations[index];
                      return CollaborationCard(
                        collaboration: collaboration,
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (ctx) => BlocProvider.value(
                                value: context.read<CollaborationsBloc>(),
                                child: CollaborationDetailScreen(
                                  collaboration: collaboration,
                                ),
                              ),
                            ),
                          );
                        },
                        onAccept: (collaboration.user.id != currentUserId)
                            ? () {
                                context.read<CollaborationsBloc>().add(
                                  AcceptCollaborationEvent(
                                    collaboration.id,
                                  ),
                                );
                              }
                            : null,
                      );
                    },
                  );
                },
              ),
            );
          }

          if (state is CollaborationsError) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(state.message, style: AppTypography.body),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () => context.read<CollaborationsBloc>().add(
                      const FetchCollaborationHistoryEvent(),
                    ),
                    child: const Text('Retry'),
                  ),
                ],
              ),
            );
          }

          return const SizedBox.shrink();
        },
      );
    }

    final provider = BlocProvider(
      create: (context) {
        final repository = CollaborationsRepositoryImpl(
          CollaborationsRemoteDataSource(ApiService()),
        );
        return CollaborationsBloc(
          getIndustriesTree: GetIndustriesTreeUseCase(repository),
          getCollaborationTypes: GetCollaborationTypesUseCase(repository),
          submitCollaboration: SubmitCollaborationUseCase(repository),
          getCollaborationHistory: GetCollaborationHistoryUseCase(repository),
          acceptCollaboration: AcceptCollaborationUseCase(repository),
        )..add(const FetchCollaborationHistoryEvent());
      },
      child: Builder(
        builder: (context) => buildBody(context),
      ),
    );

    if (!showAppBar) {
      return provider;
    }

    return Container(
      decoration: BoxDecoration(
        gradient: AppColor.screenGradient,
      ),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: const SharedAppBar(
          titleText: 'Open Collaboration',
          isTransparent: true,
          useRoundedCorners: false,
        ),
        body: provider,
      ),
    );
  }
}
