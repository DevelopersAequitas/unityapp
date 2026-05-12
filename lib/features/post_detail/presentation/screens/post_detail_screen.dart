import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/features/post_detail/data/repositories_impl/post_detail_repository_impl.dart';
import 'package:unity/features/post_detail/domain/repositories/post_detail_repository.dart';
import 'package:unity/models/post_model.dart';
import 'package:unity/services/api_service.dart';
import 'package:unity/features/post_detail/presentation/bloc/post_detail_bloc.dart';
import 'package:unity/features/post_detail/presentation/bloc/post_detail_event.dart';
import 'package:unity/features/post_detail/presentation/widgets/post_detail_view.dart';

class PostDetailScreen extends StatelessWidget {
  final PostModel post;
  final String? currentUserId;
  final String? currentUserDisplayName;

  const PostDetailScreen({
    super.key,
    required this.post,
    this.currentUserId,
    this.currentUserDisplayName,
  });

  @override
  Widget build(BuildContext context) {
    return RepositoryProvider<PostDetailRepository>(
      create: (context) => PostDetailRepositoryImpl(ApiService()),
      child: BlocProvider(
        create: (context) => PostDetailBloc(
          repository: context.read<PostDetailRepository>(),
          initialPost: post,
        )..add(LoadPostDetails(
            currentUserId: currentUserId,
            currentUserDisplayName: currentUserDisplayName,
          )),
        child: const PostDetailView(useScaffold: true),
      ),
    );
  }
}
