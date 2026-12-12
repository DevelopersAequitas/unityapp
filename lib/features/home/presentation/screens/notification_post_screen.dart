import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/di/app_dependencies.dart';
import '../../data/models/timeline_item_model.dart';
import '../../domain/entities/timeline_item_entity.dart';
import '../widgets/post_comments_bottom_sheet.dart';
import '../widgets/timeline_card.dart';

/// A notification may refer to a post outside the current feed or filters.
class NotificationPostScreen extends StatefulWidget {
  const NotificationPostScreen({
    super.key,
    required this.postId,
    required this.openComments,
  });
  final String postId;
  final bool openComments;

  @override
  State<NotificationPostScreen> createState() => _NotificationPostScreenState();
}

class _NotificationPostScreenState extends State<NotificationPostScreen> {
  late Future<TimelineItemEntity> _post;
  bool _opened = false;

  @override
  void initState() {
    super.initState();
    _post = _load();
  }

  Future<TimelineItemEntity> _load() async {
    final dio = context.read<AppDependencies>().dioClient.dio;
    final response = await dio.get(
      ApiEndpoints.postDetail(Uri.encodeComponent(widget.postId)),
    );
    final data = response.data['data'];
    final item = TimelineItemModel.fromJson(data).toEntity();
    if (item.id != widget.postId) throw StateError('Post unavailable');
    if (widget.openComments && !_opened) {
      _opened = true;
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
        await PostCommentsBottomSheet.show(
          context,
          postId: item.id,
          totalComments: item.commentsCount,
        );
        if (mounted) setState(() => _post = _load());
      });
    }
    return item;
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Post')),
    body: FutureBuilder<TimelineItemEntity>(
      future: _post,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Could not open this post.'),
                TextButton(
                  onPressed: () => setState(() => _post = _load()),
                  child: const Text('Try again'),
                ),
              ],
            ),
          );
        }
        if (!snapshot.hasData)
          return const Center(child: CircularProgressIndicator());
        return ListView(children: [TimelineCard(item: snapshot.requireData)]);
      },
    ),
  );
}
