import 'package:unity/features/profile/domain/entities/profile_entity.dart';
import 'package:unity/models/post_model.dart';
import 'package:unity/models/connection_model.dart';

abstract class ProfileRepository {
  Future<ProfileEntity> getProfile();
  Future<ProfileEntity> getMemberDetail(String id);
  Future<List<PostModel>> getUserPosts(String id, {bool isOwnProfile = false});
  Future<List<ConnectionModel>> getMyConnections();
  Future<void> refreshMembership();
  Future<String?> getReferralCode();
  Future<String?> generateReferralCode();
  Future<List<CircleJoinEntity>> getJoinedCircles();
  ProfileEntity? getCachedProfile();
}
