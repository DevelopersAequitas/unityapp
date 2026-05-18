import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/features/profile/presentation/bloc/profile_bloc.dart';
import 'package:unity/features/profile/presentation/bloc/profile_state.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/shared_widgets/app_snackbar.dart';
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

class CollaborationHistoryScreen extends StatelessWidget {
  const CollaborationHistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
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
      child: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFDDE4FF), Color(0xFFFFF1F1)],
          ),
        ),
        child: Scaffold(
          backgroundColor: Colors.transparent,
          appBar: const SharedAppBar(
            titleText: 'Collaborations',
            isTransparent: true,
            useRoundedCorners: false,
          ),
          body: BlocConsumer<CollaborationsBloc, CollaborationsState>(
            listener: (context, state) {
              if (state is CollaborationSuccess) {
                AppSnackBar.showSuccess(context, state.message);
              } else if (state is CollaborationsError) {
                AppSnackBar.showError(context, state.message);
              }
            },
            builder: (context, state) {
              if (state is CollaborationsLoading) {
                return const Center(child: CircularProgressIndicator());
              }

              if (state is CollaborationHistoryLoaded) {
                return _buildCollaborationList(
                  context,
                  state.collaborations,
                  'No collaborations found.',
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
          ),
        ),
      ),
    );
  }

  Widget _buildCollaborationList(
    BuildContext context,
    List collaborations,
    String emptyMessage,
  ) {
    if (collaborations.isEmpty) {
      return Center(
        child: Text(
          emptyMessage,
          style: AppTypography.body.withColor(AppColor.textSecondary),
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
                onAccept:
                    (collaboration.isIncomplete &&
                        collaboration.user.id != currentUserId)
                    ? () {
                        context.read<CollaborationsBloc>().add(
                          AcceptCollaborationEvent(collaboration.id),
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
}
