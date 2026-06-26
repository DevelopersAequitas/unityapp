import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/models/circle_model.dart';
import 'package:unity/services/api_service.dart';
import 'package:unity/features/circle_details/presentation/bloc/circle_details_bloc.dart';
import 'package:unity/features/circle_details/domain/usecases/circle_details_usecases.dart';
import 'package:unity/features/circle_details/data/repositories_impl/circle_details_repository_impl.dart';
import 'package:unity/features/circle_details/data/datasources/circle_details_remote_data_source.dart';
import 'package:unity/features/circle_details/presentation/screens/circle_details_screen.dart' as migrated;

class CircleDetailsScreen extends StatelessWidget {
  final CircleModel circle;

  const CircleDetailsScreen({super.key, required this.circle});

  @override
  Widget build(BuildContext context) {
    final repository = CircleDetailsRepositoryImpl(
      CircleDetailsRemoteDataSourceImpl(ApiService()),
    );
    return BlocProvider(
      create: (context) => CircleDetailsBloc(
        getCircleDetailsUseCase: GetCircleDetailsUseCase(repository),
        getCircleMembersUseCase: GetCircleMembersUseCase(repository),
        checkJoinRequestUseCase: CheckJoinRequestUseCase(repository),
      ),
      child: migrated.CircleDetailsScreen(
        circleId: circle.id,
        initialName: circle.name,
      ),
    );
  }
}
