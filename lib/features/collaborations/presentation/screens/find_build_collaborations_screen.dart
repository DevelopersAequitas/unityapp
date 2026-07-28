import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/features/collaborations/data/datasources/collaborations_remote_data_source.dart';
import 'package:unity/features/collaborations/data/repositories_impl/collaborations_repository_impl.dart';
import 'package:unity/features/collaborations/domain/usecases/accept_collaboration_usecase.dart';
import 'package:unity/features/collaborations/domain/usecases/get_collaboration_history_usecase.dart';
import 'package:unity/features/collaborations/domain/usecases/get_collaboration_types_usecase.dart';
import 'package:unity/features/collaborations/domain/usecases/get_industries_tree_usecase.dart';
import 'package:unity/features/collaborations/domain/usecases/submit_collaboration_usecase.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
import 'package:unity/services/api_service.dart';
import '../bloc/collaborations_bloc.dart';
import '../bloc/collaborations_event.dart';
import '../bloc/collaborations_state.dart';
import '../widgets/collaboration_form.dart';
import 'package:unity/shared_widgets/app_snackbar.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/services/access_control_service.dart';
import 'package:unity/features/subscription/presentation/screens/subscription_screen.dart';

class FindBuildCollaborationsScreen extends StatelessWidget {
  final bool showAppBar;
  const FindBuildCollaborationsScreen({super.key, this.showAppBar = true});

  @override
  Widget build(BuildContext context) {
    Widget buildBody(BuildContext context) {
      return BlocListener<CollaborationsBloc, CollaborationsState>(
        listener: (context, state) {
          if (state is CollaborationSubmitted) {
            if (AccessControlService.isFreePeer) {
              Navigator.of(context).pop();
              Navigator.push(context, SubscriptionScreen.route());
            } else {
              AppSnackBar.showSuccess(
                context,
                'Collaboration opportunity submitted successfully.',
              );
              Navigator.of(context).pop();
            }
          } else if (state is CollaborationsError) {
            AppSnackBar.showError(context, state.message);
          }
        },
        child: const SafeArea(child: CollaborationForm()),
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
        )..add(LoadCollaborationsInitialData());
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
          titleText: 'Find & Build Collaborations',
          isTransparent: true,
          useRoundedCorners: false,
        ),
        body: provider,
      ),
    );
  }
}
