import 'package:unity/features/profile/domain/entities/profile_entity.dart';
import 'package:unity/features/profile/domain/repositories/profile_repository.dart';
import 'package:unity/features/profile/data/datasources/profile_remote_datasource.dart';
import 'package:unity/models/post_model.dart';
import 'package:unity/models/connection_model.dart';

class ProfileRepositoryImpl implements ProfileRepository {
  final ProfileRemoteDataSource remoteDataSource;

  ProfileRepositoryImpl({required this.remoteDataSource});

  @override
  Future<ProfileEntity> getProfile() async {
    return await remoteDataSource.getProfile();
  }

  @override
  Future<ProfileEntity> getMemberDetail(String id) async {
    return await remoteDataSource.getMemberDetail(id);
  }

  @override
  Future<List<PostModel>> getUserPosts(String id, {bool isOwnProfile = false}) async {
    return await remoteDataSource.getUserPosts(id, isOwnProfile: isOwnProfile);
  }

  @override
  Future<List<ConnectionModel>> getMyConnections() async {
    return await remoteDataSource.getMyConnections();
  }

  @override
  Future<void> refreshMembership() async {
    await remoteDataSource.refreshMembership();
  }

  @override
  Future<String?> getReferralCode() async {
    return await remoteDataSource.getReferralCode();
  }

  @override
  Future<String?> generateReferralCode() async {
    return await remoteDataSource.generateReferralCode();
  }

  @override
  Future<List<CircleJoinEntity>> getJoinedCircles() async {
    return await remoteDataSource.getJoinedCircles();
  }

  @override
  ProfileEntity? getCachedProfile() {
    return remoteDataSource.getCachedProfile();
  }
}
