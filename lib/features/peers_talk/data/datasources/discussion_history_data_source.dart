import '../../../../core/constants/api_endpoints.dart';
import '../../talk_api.dart';
import '../models/discussion_history_model.dart';

abstract class DiscussionHistoryDataSource {
  Future<DiscussionHistoryModel> getPage(int page);
}

class RemoteDiscussionHistoryDataSource implements DiscussionHistoryDataSource {
  const RemoteDiscussionHistoryDataSource(this._api);
  final TalkApi _api;

  @override
  Future<DiscussionHistoryModel> getPage(int page) async =>
      DiscussionHistoryModel.fromJson(
        await _api.request(
          ApiEndpoints.peersTalkHistory,
          query: {'per_page': 20, 'page': page},
        ),
      );
}
