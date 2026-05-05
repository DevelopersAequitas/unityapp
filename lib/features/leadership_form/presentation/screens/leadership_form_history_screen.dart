import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/features/leadership_form/data/datasources/leadership_form_remote_datasource.dart';
import 'package:unity/features/leadership_form/data/repositories_impl/leadership_form_repository_impl.dart';
import 'package:unity/features/leadership_form/domain/usecases/get_leadership_form_history.dart';
import 'package:unity/features/leadership_form/presentation/bloc/leadership_form_bloc.dart';
import 'package:unity/features/leadership_form/presentation/bloc/leadership_form_state_event.dart';
import 'package:unity/features/leadership_form/presentation/widgets/submission_list.dart';
import 'package:unity/services/api_service.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
import 'package:unity/widgets/bottom_nav_bar.dart';

class LeadershipFormHistoryScreen extends StatelessWidget {
  const LeadershipFormHistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final repository = LeadershipFormRepositoryImpl(LeadershipFormRemoteDataSourceImpl(ApiService()));

    return BlocProvider(
      create: (context) => LeadershipFormBloc(getHistory: GetLeadershipFormHistory(repository))..add(LoadLeadershipFormHistory()),
      child: Scaffold(
        backgroundColor: const Color(0xFFF8FAFC),
        appBar: const SharedAppBar(titleText: 'Leadership Interest History'),
        body: const SubmissionList(),
        bottomNavigationBar: BottomNavBar(currentIndex: 2, onTap: (index) {}),
      ),
    );
  }
}
