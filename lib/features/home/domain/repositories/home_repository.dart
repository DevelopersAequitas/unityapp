import 'dart:io';
import '../entities/brand_partner_entity.dart';
import '../entities/post_comment_entity.dart';
import '../entities/post_like_entity.dart';
import '../entities/post_report_reason_entity.dart';
import '../entities/timeline_item_entity.dart';
import '../entities/timeline_pagination_entity.dart';

abstract class HomeRepository {
  Future<({List<TimelineItemEntity> items, TimelinePaginationEntity pagination})>
  getTimelineFeed({int page = 1, int perPage = 20, String? filter, String? search});

  Future<({List<TimelineItemEntity> items, TimelinePaginationEntity pagination})?> getCachedTimelineFeed();

  Future<List<BrandPartnerEntity>> getBrandPartners();

  Future<BrandPartnerEntity?> getBrandPartnerDetail(String partnerId);

  Future<void> recordBrandPartnerView(String partnerId);

  Future<void> recordBrandPartnerClick(String partnerId);

  Future<bool> submitBrandPartnerCallback({
    required String partnerId,
    required String name,
    required String phone,
    required String email,
    required String message,
  });

  Future<List<BrandPartnerEntity>> getCachedBrandPartners();

  Future<bool> toggleLike(String postId, {required bool isCurrentlyLiked});

  Future<bool> toggleSave(String postId, {required bool isCurrentlySaved});

  Future<List<PostLikeEntity>> getPostLikes(String postId, {int page = 1});

  Future<List<PostCommentEntity>> getPostComments(String postId, {int page = 1});

  Future<PostCommentEntity> addPostComment(
    String postId,
    String content, {
    List<Map<String, dynamic>> mentions = const [],
  });

  Future<String> uploadFile(File file, {void Function(double progress)? onProgress});

  Future<void> createPost({
    required String contentText,
    String visibility = 'public',
    List<Map<String, String>> media = const [],
    List<Map<String, dynamic>> mentions = const [],
  });

  Future<void> deletePost(String postId);

  Future<void> updatePost(String postId, {required String contentText});

  Future<List<PostReportReasonEntity>> getPostReportReasons();

  Future<void> reportPost(String postId, int reasonId);
}
